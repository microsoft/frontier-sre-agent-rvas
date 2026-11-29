variable "location" {
  description = "Azure region for every resource. It must be a region where Azure SRE Agent is available."
  type        = string
  default     = "swedencentral"
}

variable "resource_group_name" {
  description = "Resource group created for this lab. The SRE Agent is scoped to it."
  type        = string
  default     = "rg-sre-appsvc-rvas"
}

variable "agent_name" {
  description = "Name of the Azure SRE Agent resource."
  type        = string
  default     = "sre-appsvc-rvas"

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{0,61}[a-z0-9]$", var.agent_name))
    error_message = "agent_name must be lowercase alphanumeric with hyphens, 2-63 characters."
  }
}

variable "app_service_sku" {
  description = "App Service plan SKU. B1 is enough: one vCore makes the CPU fault easy to see."
  type        = string
  default     = "B1"
}

variable "cpu_alert_threshold_percent" {
  description = "Average plan CPU percentage that fires the high CPU alert."
  type        = number
  default     = 80
}

variable "latency_alert_threshold_seconds" {
  description = "Average HttpResponseTime in seconds that fires the high latency alert."
  type        = number
  default     = 1.5
}

variable "default_model_provider" {
  description = "LLM provider for the SRE Agent (Anthropic or MicrosoftFoundry)."
  type        = string
  default     = "Anthropic"
}

variable "default_model_name" {
  description = "LLM model name for the SRE Agent."
  type        = string
  default     = "Automatic"
}

variable "upgrade_channel" {
  description = "SRE Agent runtime upgrade channel (Stable or Preview)."
  type        = string
  default     = "Preview"
}

variable "monthly_agent_unit_limit" {
  description = "Monthly agent unit limit for the SRE Agent."
  type        = number
  default     = 10000
}
