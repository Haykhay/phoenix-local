# Phoenix local AWS (Floci) — the standard. Per-agent isolation via PROJECT.
# Each agent: `make up PROJECT=phoenix-<me>` → own container, own state.

PROJECT ?= phoenix
PORT    ?= 4566
COMPOSE := docker compose -p $(PROJECT)

AZ_PORT    ?= 4577
AZ_COMPOSE := docker compose -f docker-compose.az.yml -p $(PROJECT)-az

.PHONY: up down reset seed wait logs sh verify-backstage up-az down-az reset-az wait-az smoke-az

up: ## start this agent's Floci instance and wait for it
	$(COMPOSE) up -d
	$(MAKE) wait

down: ## stop and remove it (keeps the data volume)
	$(COMPOSE) down

reset: ## wipe everything (container + data volume)
	$(COMPOSE) down -v

wait: ## block until the endpoint answers
	@until curl -s "http://localhost:$(PORT)/" -o /dev/null; do sleep 0.2; done
	@echo "floci ready on :$(PORT)"

seed: ## apply the Layer 0 baseline (org + landing zone + OUs + registry) into Floci
	./seed/seed.sh

smoke: ## apply the self-contained smoke (org + Control Tower + DynamoDB) against Floci
	terraform -chdir=smoke init -input=false
	terraform -chdir=smoke apply -auto-approve -input=false
	terraform -chdir=smoke output

verify-backstage: ## verify all Phoenix repos together through Backstage and Floci
	./scripts/verify-backstage-integration.sh

logs: ## follow Floci logs
	$(COMPOSE) logs -f floci

sh: ## shell into the Floci container
	$(COMPOSE) exec floci sh

# --- Azure (floci-az) --------------------------------------------------------
up-az: ## start this agent's floci-az instance and wait for it
	$(AZ_COMPOSE) up -d
	$(MAKE) wait-az

down-az: ## stop floci-az (keeps the data volume)
	$(AZ_COMPOSE) down

reset-az: ## wipe floci-az (container + data volume)
	$(AZ_COMPOSE) down -v

wait-az: ## block until the floci-az endpoint answers (TLS)
	@until curl -sk "https://localhost:$(AZ_PORT)/" -o /dev/null; do sleep 0.2; done
	@echo "floci-az ready on :$(AZ_PORT)"

smoke-az: ## apply the self-contained smoke (management group + resource group) against floci-az
	terraform -chdir=smoke-az init -input=false
	terraform -chdir=smoke-az apply -auto-approve -input=false
	terraform -chdir=smoke-az output
