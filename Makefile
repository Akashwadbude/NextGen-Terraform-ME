# Usage:
#   make preflight ENV=nonprod          lists what is still missing, changes nothing
#   make tunnel    ENV=nonprod          kubectl access to the private cluster
#   make init  STACK=live/nonprod/me-central-1/01-network
#   make plan  STACK=live/nonprod/me-central-1/01-network
#   make apply STACK=live/nonprod/me-central-1/01-network
STACK ?=
ENV   ?= nonprod

.PHONY: tunnel preflight check fmt init plan apply validate

check:
	@test -n "$(STACK)" || (echo "Set STACK=live/<env>/<region>/<stack>"; exit 1)

tunnel:
	@scripts/kube-tunnel.sh $(ENV)

preflight:
	@scripts/preflight.sh $(ENV)

fmt:
	terraform fmt -recursive

init: check
	cd $(STACK) && terraform init -backend-config=../backend.hcl -input=false

validate: init
	cd $(STACK) && terraform validate

plan: init
	cd $(STACK) && terraform plan -input=false -out=tfplan

apply: check
	cd $(STACK) && terraform apply -input=false tfplan
