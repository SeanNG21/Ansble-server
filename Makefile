# ============================================================
# Seansea Infra Ansible - Makefile
# ============================================================
.PHONY: help ping baseline setup zookeeper kafka mariadb redis haproxy api portal all
.PHONY: check lint gen-passwords gen-passwords-auto migrate-ssh
.PHONY: vault-edit vault-encrypt vault-decrypt facts list-hosts graph

INVENTORY  ?= inventories/prod
EXTRA_ARGS ?=

help:
	@echo ""
	@echo "  Seansea Infrastructure Ansible"
	@echo "  ============================================"
	@echo ""
	@echo "  SETUP LẦN ĐẦU (theo thứ tự):"
	@echo "  1. make gen-passwords         # Tạo SHA-512 hash 3 admin users"
	@echo "  2. make vault-encrypt         # Encrypt group_vars/vault.yml"
	@echo "  3. make migrate-ssh           # Chuyển SSH port 22 -> 22122"
	@echo "  4. make baseline              # OS baseline toàn bộ servers"
	@echo "  5. make setup                 # Cấu hình management servers"
	@echo "  6. make zookeeper             # Deploy Zookeeper cluster"
	@echo "  7. make kafka                 # Deploy Kafka cluster"
	@echo "  8. make mariadb               # Deploy MariaDB Galera"
	@echo "  9. make redis                 # Deploy Redis + Sentinel"
	@echo " 10. make haproxy               # Deploy HAProxy"
	@echo " 11. make api                   # Chuẩn bị API environment"
	@echo " 12. make portal                # Chuẩn bị Portal environment"
	@echo ""
	@echo "  HOẶC deploy tất cả:"
	@echo "  make all"
	@echo ""
	@echo "  OPTIONS:"
	@echo "  make baseline INVENTORY=inventories/staging"
	@echo "  make kafka EXTRA_ARGS='--limit kafka1'"
	@echo ""

gen-passwords:
	python3 scripts/generate-password-hashes.py

gen-passwords-auto:
	python3 scripts/generate-password-hashes.py --auto

migrate-ssh:
	@echo "Migrating SSH port 22 -> 22122 on all servers..."
	ansible-playbook -i $(INVENTORY) playbooks/migrate-ssh-port.yml \
	  --extra-vars "ansible_port=22" \
	  --ask-vault-pass $(EXTRA_ARGS)

ping:
	ansible all -i $(INVENTORY) -m ping --ask-vault-pass

baseline:
	ansible-playbook -i $(INVENTORY) playbooks/os-baseline.yml \
	  --ask-vault-pass $(EXTRA_ARGS)

setup:
	ansible-playbook -i $(INVENTORY) playbooks/setup-servers.yml \
	  --ask-vault-pass $(EXTRA_ARGS)

zookeeper:
	ansible-playbook -i $(INVENTORY) playbooks/zookeeper.yml \
	  --ask-vault-pass $(EXTRA_ARGS)

kafka:
	ansible-playbook -i $(INVENTORY) playbooks/kafka.yml \
	  --ask-vault-pass $(EXTRA_ARGS)

mariadb:
	ansible-playbook -i $(INVENTORY) playbooks/mariadb.yml \
	  --ask-vault-pass $(EXTRA_ARGS)

redis:
	ansible-playbook -i $(INVENTORY) playbooks/redis.yml \
	  --ask-vault-pass $(EXTRA_ARGS)

haproxy:
	ansible-playbook -i $(INVENTORY) playbooks/haproxy.yml \
	  --ask-vault-pass $(EXTRA_ARGS)

api:
	ansible-playbook -i $(INVENTORY) playbooks/api-env.yml \
	  --ask-vault-pass $(EXTRA_ARGS)

portal:
	ansible-playbook -i $(INVENTORY) playbooks/portal-env.yml \
	  --ask-vault-pass $(EXTRA_ARGS)

all:
	ansible-playbook -i $(INVENTORY) playbooks/site.yml \
	  --ask-vault-pass $(EXTRA_ARGS)

check:
	ansible-playbook -i $(INVENTORY) playbooks/site.yml \
	  --check --diff --ask-vault-pass $(EXTRA_ARGS)

lint:
	ansible-lint playbooks/site.yml

vault-edit:
	ansible-vault edit group_vars/vault.yml

vault-encrypt:
	ansible-vault encrypt group_vars/vault.yml

vault-decrypt:
	ansible-vault decrypt group_vars/vault.yml

facts:
	@if [ -z "$(HOST)" ]; then echo "Usage: make facts HOST=<hostname>"; exit 1; fi
	ansible -i $(INVENTORY) $(HOST) -m setup --ask-vault-pass

list-hosts:
	ansible-inventory -i $(INVENTORY) --list

graph:
	ansible-inventory -i $(INVENTORY) --graph

rotate-passwords:
	ansible-playbook -i $(INVENTORY) playbooks/rotate-passwords.yml \
	  --ask-vault-pass $(EXTRA_ARGS)

gen-shared:
	@read -p "Nhap password chung: " pwd; \
	python3 scripts/generate-password-hashes.py --shared "$$pwd"
