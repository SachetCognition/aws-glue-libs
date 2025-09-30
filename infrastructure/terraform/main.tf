
terraform {
  required_version = ">= 1.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
}

provider "azurerm" {
  features {}
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "location" {
  description = "Azure region for resources"
  type        = string
  default     = "East US 2"
}

variable "resource_group_name" {
  description = "Name of the resource group"
  type        = string
}

variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default = {
    project     = "aws-glue-migration"
    managedBy   = "terraform"
    costCenter  = "data-engineering"
  }
}

locals {
  resource_prefix      = "adf-glue-migration"
  data_factory_name    = "${local.resource_prefix}-${var.environment}-${random_string.suffix.result}"
  storage_account_name = replace("${local.resource_prefix}${var.environment}${random_string.suffix.result}", "-", "")
  key_vault_name       = "${local.resource_prefix}-kv-${var.environment}-${random_string.suffix.result}"
}

resource "random_string" "suffix" {
  length  = 8
  special = false
  upper   = false
}

data "azurerm_resource_group" "main" {
  name = var.resource_group_name
}

resource "azurerm_data_factory" "main" {
  name                = local.data_factory_name
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  tags                = var.tags

  identity {
    type = "SystemAssigned"
  }
}

resource "azurerm_storage_account" "main" {
  name                     = local.storage_account_name
  resource_group_name      = data.azurerm_resource_group.main.name
  location                 = data.azurerm_resource_group.main.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  account_kind             = "StorageV2"
  access_tier              = "Hot"

  allow_nested_items_to_be_public = false
  https_traffic_only_enabled      = true
  min_tls_version                 = "TLS1_2"

  tags = var.tags
}

resource "azurerm_storage_container" "raw_data" {
  name                  = "raw-data"
  storage_account_name  = azurerm_storage_account.main.name
  container_access_type = "private"
}

resource "azurerm_storage_container" "processed_data" {
  name                  = "processed-data"
  storage_account_name  = azurerm_storage_account.main.name
  container_access_type = "private"
}

resource "azurerm_storage_container" "staging" {
  name                  = "staging"
  storage_account_name  = azurerm_storage_account.main.name
  container_access_type = "private"
}

resource "azurerm_key_vault" "main" {
  name                = local.key_vault_name
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  tenant_id           = data.azurerm_client_config.current.tenant_id
  sku_name            = "standard"

  enable_rbac_authorization = true
  soft_delete_retention_days = 7

  tags = var.tags
}

data "azurerm_client_config" "current" {}

resource "azurerm_data_factory_integration_runtime_azure" "main" {
  name            = "AzureIntegrationRuntime"
  data_factory_id = azurerm_data_factory.main.id
  location        = data.azurerm_resource_group.main.location

  compute_type    = "General"
  core_count      = 8
  time_to_live_min = 10
}

resource "azurerm_data_factory_linked_service_azure_blob_storage" "main" {
  name            = "AzureBlobStorage_LinkedService"
  data_factory_id = azurerm_data_factory.main.id

  connection_string = azurerm_storage_account.main.primary_connection_string
}

output "data_factory_name" {
  description = "Name of the created Data Factory"
  value       = azurerm_data_factory.main.name
}

output "storage_account_name" {
  description = "Name of the created Storage Account"
  value       = azurerm_storage_account.main.name
}

output "key_vault_name" {
  description = "Name of the created Key Vault"
  value       = azurerm_key_vault.main.name
}

output "resource_group_name" {
  description = "Name of the resource group"
  value       = data.azurerm_resource_group.main.name
}
