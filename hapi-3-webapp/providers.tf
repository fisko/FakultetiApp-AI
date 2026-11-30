# providers.tf — cilat plugin-e përdor Terraform (provider-at) dhe cilat versione.
# "terraform init" i shkarkon; versionet ruhen te .terraform.lock.hcl (commit-ohet).

terraform {
  required_version = ">= 1.6"

  required_providers {
    # azurerm = provider-i zyrtar për Azure (ka Foundry: cognitive_account, project, deployment)
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
    # random = prapashtesë e rastësishme, sepse emri i Foundry duhet të jetë unik në botë
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "azurerm" {
  subscription_id = var.subscription_id
  features {}
}
