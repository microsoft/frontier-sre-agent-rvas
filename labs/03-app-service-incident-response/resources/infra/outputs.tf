output "subscription_id" {
  description = "Subscription that holds the lab."
  value       = data.azurerm_client_config.current.subscription_id
}

output "resource_group_name" {
  description = "Resource group that holds the lab and the SRE Agent."
  value       = azurerm_resource_group.main.name
}

output "web_app_name" {
  description = "App Service that hosts the API."
  value       = azurerm_linux_web_app.api.name
}

output "web_app_url" {
  description = "Public URL of the API."
  value       = "https://${azurerm_linux_web_app.api.default_hostname}"
}

output "cosmos_account_name" {
  description = "Cosmos DB account that the API uses."
  value       = azurerm_cosmosdb_account.main.name
}

output "app_service_plan_name" {
  description = "App Service plan that hosts the API."
  value       = azurerm_service_plan.main.name
}

output "admin_key" {
  description = "Value for the X-Admin-Key header on the /admin fault endpoints."
  value       = random_password.admin_key.result
  sensitive   = true
}

output "log_analytics_workspace_name" {
  description = "Log Analytics workspace that receives app and Cosmos logs."
  value       = azurerm_log_analytics_workspace.main.name
}

output "sre_agent_name" {
  description = "Azure SRE Agent resource name."
  value       = azapi_resource.sre_agent.name
}
