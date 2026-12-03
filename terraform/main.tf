terraform {
  required_version = ">= 1.6"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.15"
    }
  }
}
provider "azurerm" {
  features {}
}
variable "location" {
  type    = string
  default = "germanywestcentral"
}
variable "storage_account_name" {
  type        = string
  description = "Globally unique, 3 to 24 lowercase letters and digits."
}
variable "aks_subnet_id" {
  type        = string
  description = "Subnet of the AKS nodes that run the restic CronJob."
}
# The backup target lives in its own resource group, outside the AKS
# node resource group and outside the Terraform state of the cluster.
resource "azurerm_resource_group" "backup" {
  name     = "rg-viya-backup"
  location = var.location
}
resource "azurerm_storage_account" "backup" {
  name                            = var.storage_account_name
  resource_group_name             = azurerm_resource_group.backup.name
  location                        = azurerm_resource_group.backup.location
  account_kind                    = "StorageV2"
  account_tier                    = "Standard"
  account_replication_type        = "ZRS"
  access_tier                     = "Cold"
  min_tls_version                 = "TLS1_2"
  https_traffic_only_enabled      = true
  allow_nested_items_to_be_public = false
  blob_properties {
    delete_retention_policy {
      days = 14
    }
    container_delete_retention_policy {
      days = 14
    }
  }
  network_rules {
    default_action             = "Deny"
    bypass                     = ["AzureServices"]
    virtual_network_subnet_ids = [var.aks_subnet_id]
  }
}
resource "azurerm_storage_container" "restic" {
  name                  = "restic-viya"
  storage_account_id    = azurerm_storage_account.backup.id
  container_access_type = "private"
}
# A CanNotDelete lock stops "terraform destroy" in the wrong workspace
# and a click in the portal. It does not stop data plane deletes.
resource "azurerm_management_lock" "backup" {
  name       = "do-not-delete-backups"
  scope      = azurerm_storage_account.backup.id
  lock_level = "CanNotDelete"
  notes      = "Off-cluster backups for SAS Viya. Remove only on purpose."
}
