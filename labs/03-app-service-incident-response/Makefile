# App Service incident response lab: Azure infrastructure, API deployment, agent config and fault scenarios.
#
# Usage (run from labs/03-app-service-incident-response/):
#   make preflight
#   make deploy                 # infra + API + agent configuration
#   make traffic                # steady background traffic for the API
#   make trigger-cpu            # then: make restore-cpu
#   make trigger-cosmos         # then: make restore-cosmos
#   make trigger-latency        # then: make restore-latency
#   make destroy
#
# Key variables (see resources/infra/variables.tf for the full list):
#   location             - Azure region (default: swedencentral)
#   resource_group_name  - resource group created for this lab (default: rg-sre-appsvc-rvas)
INFRA_DIR := resources/infra
API_DIR := resources/api
SCENARIOS := resources/scenarios/scripts
CONFIG_SCRIPT := bash resources/infra/scripts/sre-agent-config.sh
TF_VARS ?=

.DEFAULT_GOAL := deploy

.PHONY: preflight infra deploy-app config-agent deploy destroy outputs validate-lab \
	traffic trigger-cpu restore-cpu trigger-cosmos restore-cosmos trigger-latency restore-latency

## preflight: read-only checks (tools, Azure login, resource providers)
preflight:
	bash "$(INFRA_DIR)/scripts/preflight.sh"

## infra: check prerequisites, then run terraform init + apply in resources/infra
infra: preflight
	terraform -chdir="$(INFRA_DIR)" init
	terraform -chdir="$(INFRA_DIR)" apply $(TF_VARS)

## deploy-app: publish the .NET API and zip-deploy it to the web app
deploy-app:
	bash "$(SCENARIOS)/deploy-app.sh"

## config-agent: apply the incident platform, response plans, subagent and skill to the agent
config-agent:
	bash "$(SCENARIOS)/config-agent.sh"

## deploy: infra, then API, then agent configuration
deploy: infra deploy-app config-agent

## destroy: destroy all infrastructure managed by this lab's Terraform state
destroy:
	terraform -chdir="$(INFRA_DIR)" init
	terraform -chdir="$(INFRA_DIR)" destroy $(TF_VARS)

## outputs: print web app URL, names and agent details
outputs:
	terraform -chdir="$(INFRA_DIR)" output

## validate-lab: check that the API, alerts and agent configuration are in place
validate-lab:
	bash "$(SCENARIOS)/validate.sh"

## traffic: send steady requests to the API (Ctrl+C to stop)
traffic:
	bash "$(SCENARIOS)/generate-traffic.sh"

## trigger-cpu / restore-cpu: Challenge 02
trigger-cpu:
	bash "$(SCENARIOS)/trigger-cpu.sh"
restore-cpu:
	bash "$(SCENARIOS)/restore-cpu.sh"

## trigger-cosmos / restore-cosmos: Challenge 03
trigger-cosmos:
	bash "$(SCENARIOS)/trigger-cosmos-public-access.sh"
restore-cosmos:
	bash "$(SCENARIOS)/restore-cosmos-public-access.sh"

## trigger-latency / restore-latency: Challenge 04
trigger-latency:
	bash "$(SCENARIOS)/trigger-latency.sh"
restore-latency:
	bash "$(SCENARIOS)/restore-latency.sh"
