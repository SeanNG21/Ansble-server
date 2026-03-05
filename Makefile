# ============================================================
# busuu Infra Ansible - Makefile
# ============================================================
.PHONY: help ping baseline zookeeper kafka mariadb redis haproxy api all check lint

INVENTORY ?= inventories/prod
EXTRA_ARGS ?=

help:
	@echo ""
	@echo "  busuu Infrastructure Ansible - Available Commands"
	@echo "  ===================================================="
	@echo "  make ping                  # Test connectivity to all hosts"
	@echo "  make baseline              # Apply OS baseline to all servers"
	@echo "  make setup                 # Configure setup/management servers"
	@echo "  make zookeeper             # Deploy Zookeeper cluster"
	@echo "  make kafka                 # Deploy Kafka cluster"
	@echo "  make mariadb               # Deploy MariaDB Galera cluster"
	@echo "  make redis                 # Deploy Redis + Sentinel"
	@echo "  make haproxy               # Deploy HAProxy"
	@echo "  make api                   # Prepare API environment"
	@echo "  make all                   # Deploy everything (full site.yml)"
	@echo "  make check                 # Dry-run (check mode)"
	@echo "  make lint                  # Lint all playbooks"
	@echo "  make facts HOST=<host>     # Gather facts from a host"
	@echo ""
	@echo "  Options:"
	@echo "  make baseline INVENTORY=inventories/staging"
	@echo "  make kafka EXTRA_ARGS='--limit kafka1'"
	@echo ""

ping:
	ansible all -i $(INVENTORY) -m ping

baseline:
	ansible-playbook -i $(INVENTORY) playbooks/os-baseline.yml $(EXTRA_ARGS)

setup:
	ansible-playbook -i $(INVENTORY) playbooks/setup-servers.yml $(EXTRA_ARGS)

zookeeper:
	ansible-playbook -i $(INVENTORY) playbooks/zookeeper.yml $(EXTRA_ARGS)

kafka:
	ansible-playbook -i $(INVENTORY) playbooks/kafka.yml $(EXTRA_ARGS)

mariadb:
	ansible-playbook -i $(INVENTORY) playbooks/mariadb.yml $(EXTRA_ARGS)

redis:
	ansible-playbook -i $(INVENTORY) playbooks/redis.yml $(EXTRA_ARGS)

haproxy:
	ansible-playbook -i $(INVENTORY) playbooks/haproxy.yml $(EXTRA_ARGS)

api:
	ansible-playbook -i $(INVENTORY) playbooks/api-env.yml $(EXTRA_ARGS)

portal:
	ansible-playbook -i $(INVENTORY) playbooks/portal-env.yml $(EXTRA_ARGS)

all:
	ansible-playbook -i $(INVENTORY) playbooks/site.yml $(EXTRA_ARGS)

check:
	ansible-playbook -i $(INVENTORY) playbooks/site.yml --check --diff $(EXTRA_ARGS)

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
	ansible -i $(INVENTORY) $(HOST) -m setup

list-hosts:
	ansible-inventory -i $(INVENTORY) --list

graph:
	ansible-inventory -i $(INVENTORY) --graph
