# main.tf — Resource Group (ekzistues) + Foundry (resource) + Foundry Project.
#
# Struktura e Foundry në Azure:
#   Resource Group rg-<emri> (ekziston; e krijoi profesori)
#    └── Foundry resource   (azurerm_cognitive_account, kind = "AIServices")  = "shtëpia" e AI-së
#         └── Project       (azurerm_cognitive_account_project)               = hapësira e punës e një ekipi/aplikacioni

resource "random_string" "suffix" {
  length  = 5
  lower   = true
  upper   = false
  numeric = true
  special = false
}

locals {
  prapashtesa = random_string.suffix.result

  tags = merge(
    {
      projekti = "FakultetiApp-AI"
      studenti = var.emri
      krijuar  = "terraform"
    },
    # skadon = data për pastrim automatik (skripti pastro-skaduar.ps1 te repo-ja FakultetiApp-Terraform)
    var.skadon == "" ? {} : { skadon = var.skadon },
  )
}

# Grupi EKZISTON (profesori e ka krijuar dhe ju ka dhënë leje vetëm aty), prandaj e LEXOJMË me "data", nuk e krijojmë.
# Rrjedhimisht "terraform destroy" fshin vetëm burimet AI, jo grupin dhe as burimet e mësimeve të tjera.
# Grupi është në East US; burimet AI shkojnë në var.location (swedencentral), sepse aty ka modele. Kjo lejohet.
data "azurerm_resource_group" "rg" {
  name = "rg-${var.emri}"
}

# Foundry resource: shërbimi kryesor. kind="AIServices" = Foundry (modele, agjentë, Speech, Vision...)
resource "azurerm_cognitive_account" "foundry" {
  name                = "ai-${var.emri}-${local.prapashtesa}"
  location            = var.location
  resource_group_name = data.azurerm_resource_group.rg.name
  kind                = "AIServices"
  sku_name            = "S0" # i vetmi nivel; paguan vetëm sipas përdorimit (pay-as-you-go)

  # Domeni i veçantë: i detyrueshëm për Entra ID dhe për projektet. Bëhet https://<emri>.cognitiveservices.azure.com
  custom_subdomain_name = "ai-${var.emri}-${local.prapashtesa}"

  # Lejon krijimin e projekteve brenda këtij resource
  project_management_enabled = true

  # Pa çelësa (API keys): hyhet VETËM me Entra ID dhe role. Më e sigurt, nuk ka çfarë të rrjedhë.
  local_auth_enabled = false

  # Identiteti i vetë Foundry (për lidhje me shërbime të tjera më vonë)
  identity {
    type = "SystemAssigned"
  }

  tags = local.tags
}

# Project: hapësira e punës. Modelet, agjentët dhe të dhënat organizohen sipas projekteve.
resource "azurerm_cognitive_account_project" "projekti" {
  name                 = "projekti-${var.emri}"
  cognitive_account_id = azurerm_cognitive_account.foundry.id
  location             = var.location
  display_name         = "Projekti i ${var.emri}"
  description          = "Projekt mësimor i Fakultetit të Informatikës"

  identity {
    type = "SystemAssigned"
  }

  tags = local.tags
}
