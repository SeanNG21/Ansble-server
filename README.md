# Seansea Infrastructure Ansible

Ansible project để tự động hóa việc cấu hình và triển khai toàn bộ hạ tầng HCI Seansea.

## Kiến trúc tổng quan

```
Seansea-infra-ansible/
├── inventories/
│   ├── prod/hosts          # Inventory Production
│   └── staging/hosts       # Inventory Staging
├── playbooks/
│   ├── site.yml            # Master playbook
│   ├── os-baseline.yml     # OS chuẩn hóa
│   ├── setup-servers.yml   # Setup/management servers
│   ├── zookeeper.yml       # Zookeeper cluster
│   ├── kafka.yml           # Kafka cluster
│   ├── mariadb.yml         # MariaDB Galera cluster
│   ├── redis.yml           # Redis + Sentinel
│   ├── haproxy.yml         # HAProxy load balancer
│   ├── api-env.yml         # API environment
│   └── portal-env.yml      # Portal environment
├── roles/
│   ├── common/             # OS baseline, packages, sysctl, ssh
│   ├── firewall/           # iptables configuration
│   ├── fail2ban/           # Fail2ban IPS
│   ├── clamav/             # ClamAV antivirus
│   ├── zookeeper/          # Zookeeper service
│   ├── kafka/              # Kafka broker
│   ├── mariadb/            # MariaDB + Galera
│   ├── redis/              # Redis master/replica/sentinel
│   ├── haproxy/            # HAProxy
│   └── api_env/            # API server environment
├── group_vars/
│   ├── all.yml             # Global variables
│   ├── db_servers.yml      # MariaDB variables
│   ├── kafka_servers.yml   # Kafka variables
│   ├── zookeeper_servers.yml
│   ├── redis_servers.yml   # Redis variables
│   ├── api_servers.yml     # API server variables
│   └── vault.yml           # Encrypted secrets
├── ansible.cfg             # Ansible configuration
└── Makefile                # Shortcuts

```

## IP Planning

| Server Group       | Hostnames              | IP Range       |
|--------------------|------------------------|----------------|
| Setup/Mgmt         | sys-setup[1-2]         | 10.10.0.11-12  |
| Portal             | portal[1-2]            | 10.10.1.11-12  |
| API                | api[1-2]               | 10.10.2.11-12  |
| Database (MariaDB) | db[1-3]                | 10.10.3.11-13  |
| Batch              | batch[1-3]             | 10.10.4.11-13  |
| Zookeeper          | (co-located with DB)   | 10.10.3.11-13  |
| Kafka              | (co-located with Batch)| 10.10.4.11-13  |
| Redis              | redis[1-3]             | 10.10.5.11-13  |
| HAProxy            | haproxy[1-2]           | 10.10.5.21-22  |

## Yêu cầu

### Control Node (sys-setup1/2)
```bash
# Cài Ansible
apt install ansible python3-pip
pip3 install PyMySQL redis kazoo boto3

# Tạo SSH key
ssh-keygen -t rsa -b 4096 -f ~/.ssh/Seansea_ansible_rsa

# Copy key sang tất cả managed nodes
ssh-copy-id -i ~/.ssh/Seansea_ansible_rsa ansible@<host>
```

### Managed Nodes
- Ubuntu 20.04 LTS
- User `ansible` với sudo không cần password
- SSH key của control node trong `~/.ssh/authorized_keys`

## Sử dụng

### Lần đầu - Full Deploy

```bash
# 1. Encrypt vault
ansible-vault encrypt group_vars/vault.yml

# 2. Test connectivity
make ping

# 3. Deploy toàn bộ (theo thứ tự)
make baseline        # OS baseline tất cả servers
make setup           # Cấu hình management servers
make zookeeper       # Deploy Zookeeper cluster
make kafka           # Deploy Kafka cluster
make mariadb         # Deploy MariaDB Galera
make redis           # Deploy Redis + Sentinel
make haproxy         # Deploy HAProxy
make api             # Chuẩn bị API environment
make portal          # Chuẩn bị Portal environment

# Hoặc deploy tất cả cùng lúc
make all
```

### Deploy từng phần

```bash
# Chỉ deploy trên staging
make baseline INVENTORY=inventories/staging

# Deploy với tag cụ thể
ansible-playbook -i inventories/prod playbooks/os-baseline.yml --tags sysctl

# Chỉ chạy trên một host
make kafka EXTRA_ARGS="--limit kafka1"

# Dry-run (check mode)
make check

# Xem diff
ansible-playbook -i inventories/prod playbooks/mariadb.yml --check --diff
```

### Vault Management

```bash
# Encrypt vault
make vault-encrypt

# Decrypt để chỉnh sửa
make vault-decrypt

# Edit trực tiếp
make vault-edit
```

## Components

### OS Baseline
- Ubuntu 20.04 chuẩn hóa
- Packages cần thiết (htop, iotop, curl, vim...)
- Sysctl tuning (network, VM, security)
- System limits (nofile, nproc, memlock)
- SSH hardening (no root, key-only, strong ciphers)
- Chrony NTP
- Bashrc/profile chuẩn
- Logrotate
- Hostname + /etc/hosts

### Security
- **iptables**: Default DROP, cho phép theo role
- **fail2ban**: Ban SSH brute-force, Nginx, MySQL
- **ClamAV**: Daily scan, auto-update signatures

### Zookeeper Cluster (3 nodes)
- Version 3.8.3
- Ports: 2181 (client), 2888 (leader), 3888 (election)
- Systemd service
- JVM heap tuning

### Kafka Cluster (3 nodes)
- Version 3.6.1
- Replication factor: 3, Min ISR: 2
- Topics: Seansea.transactions, notifications, audit, batch.jobs
- JMX monitoring enabled

### MariaDB Galera Cluster (3 nodes)
- MariaDB 10.11 + Galera 4
- SST via mariabackup
- InnoDB performance tuning
- Databases: Seansea_core, Seansea_portal, Seansea_batch

### Redis (1 Master + 2 Replica + 3 Sentinel)
- Redis 7.2
- Sentinel failover tự động
- HAProxy cho load balancing

### HAProxy
- Frontend port 6380 → Redis master
- Stats tại :8404/stats
- TCP health check via Redis commands

### API Environment
- Java 17 (OpenJDK)
- Spring Boot với systemd
- Nginx reverse proxy với SSL
- Connection pool → MariaDB, Redis, Kafka

## Troubleshooting

```bash
# Check Zookeeper health
echo ruok | nc 10.10.3.11 2181

# Check Kafka brokers
kafka-topics.sh --list --bootstrap-server 10.10.4.11:9092

# Check Galera cluster size
mysql -uroot -p -e "SHOW STATUS LIKE 'wsrep_cluster_size';"

# Check Redis replication
redis-cli -a <password> info replication

# Check Sentinel
redis-cli -p 26379 sentinel masters

# Check HAProxy stats
curl -u admin:password http://10.10.5.21:8404/stats
```

## License

Internal - Seansea Infrastructure Team
