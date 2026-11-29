# Azure SRE Agent (Microsoft.App/agents) is not in the azurerm provider yet, so it uses azapi.
# The schema follows the Terraform template in microsoft/sre-agent (sreagent-templates/terraform).
# Capabilities (incident platform, response plans, subagent, skill) are applied afterwards with
# `make config-agent`, because they use the agent data plane.

locals {
  reader_role_id          = "acdd72a7-3385-48ef-bd42-f606fba81ae7"
  log_analytics_reader_id = "73c42c96-874c-492b-b04d-ab87d138a893"
  monitoring_reader_id    = "43d0d8ad-25c7-4714-9337-8ba259a9fe05"
  contributor_role_id     = "b24988ac-6180-42a0-ab88-20f7382dd24c"
  sre_agent_admin_role_id = "e79298df-d852-4c6d-84f9-5d13249d1e55"
}

resource "azurerm_user_assigned_identity" "agent" {
  name                = "id-${var.agent_name}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  tags                = local.tags
}

resource "azurerm_application_insights" "agent" {
  name                = "appi-${var.agent_name}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  workspace_id        = azurerm_log_analytics_workspace.main.id
  application_type    = "web"
  tags                = local.tags
}

# Reader, Log Analytics Reader and Monitoring Reader let the agent investigate.
# Contributor lets it run the infrastructure fixes you approve in Review mode.
resource "azurerm_role_assignment" "agent_reader" {
  scope              = azurerm_resource_group.main.id
  role_definition_id = "/subscriptions/${data.azurerm_client_config.current.subscription_id}/providers/Microsoft.Authorization/roleDefinitions/${local.reader_role_id}"
  principal_id       = azurerm_user_assigned_identity.agent.principal_id
  principal_type     = "ServicePrincipal"
}

resource "azurerm_role_assignment" "agent_log_analytics_reader" {
  scope              = azurerm_resource_group.main.id
  role_definition_id = "/subscriptions/${data.azurerm_client_config.current.subscription_id}/providers/Microsoft.Authorization/roleDefinitions/${local.log_analytics_reader_id}"
  principal_id       = azurerm_user_assigned_identity.agent.principal_id
  principal_type     = "ServicePrincipal"
}

resource "azurerm_role_assignment" "agent_monitoring_reader" {
  scope              = azurerm_resource_group.main.id
  role_definition_id = "/subscriptions/${data.azurerm_client_config.current.subscription_id}/providers/Microsoft.Authorization/roleDefinitions/${local.monitoring_reader_id}"
  principal_id       = azurerm_user_assigned_identity.agent.principal_id
  principal_type     = "ServicePrincipal"
}

resource "azurerm_role_assignment" "agent_contributor" {
  scope              = azurerm_resource_group.main.id
  role_definition_id = "/subscriptions/${data.azurerm_client_config.current.subscription_id}/providers/Microsoft.Authorization/roleDefinitions/${local.contributor_role_id}"
  principal_id       = azurerm_user_assigned_identity.agent.principal_id
  principal_type     = "ServicePrincipal"
}

resource "azapi_resource" "sre_agent" {
  schema_validation_enabled = false
  type                      = "Microsoft.App/agents@2025-05-01-preview"
  name                      = var.agent_name
  location                  = azurerm_resource_group.main.location
  parent_id                 = azurerm_resource_group.main.id
  tags                      = local.tags

  identity {
    type         = "SystemAssigned, UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.agent.id]
  }

  body = {
    properties = {
      knowledgeGraphConfiguration = {
        identity         = azurerm_user_assigned_identity.agent.id
        managedResources = [azurerm_resource_group.main.id]
      }
      actionConfiguration = {
        accessLevel = "High"
        identity    = azurerm_user_assigned_identity.agent.id
        mode        = "Review"
      }
      logConfiguration = {
        applicationInsightsConfiguration = {
          appId            = azurerm_application_insights.agent.app_id
          connectionString = azurerm_application_insights.agent.connection_string
        }
      }
      upgradeChannel        = var.upgrade_channel
      monthlyAgentUnitLimit = var.monthly_agent_unit_limit
      defaultModel = {
        provider = var.default_model_provider
        name     = var.default_model_name
      }
      experimentalSettings = {
        EnableWorkspaceTools = true
        EnableHttpTriggers   = true
        EnableV2AgentLoop    = true
      }
    }
  }

  depends_on = [
    azurerm_role_assignment.agent_reader,
    azurerm_role_assignment.agent_log_analytics_reader,
    azurerm_role_assignment.agent_monitoring_reader,
    azurerm_role_assignment.agent_contributor,
  ]
}

# Lets the person running Terraform use the agent in the portal and apply its configuration.
resource "azurerm_role_assignment" "agent_admin" {
  scope              = azapi_resource.sre_agent.id
  role_definition_id = "/subscriptions/${data.azurerm_client_config.current.subscription_id}/providers/Microsoft.Authorization/roleDefinitions/${local.sre_agent_admin_role_id}"
  principal_id       = data.azurerm_client_config.current.object_id
}
