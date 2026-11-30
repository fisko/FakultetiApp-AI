# webapp.tf — hapi 3: Web App me Managed Identity që e thërret modelin pa çelës.
#
# Rrjedha e sigurisë:
#   Web App --(Managed Identity)--> Entra ID jep token --> Foundry kontrollon rolin --> modeli përgjigjet
# Asnjë fjalëkalim apo API key nuk ruhet askund.

data "azurerm_client_config" "aktuale" {}

resource "azurerm_service_plan" "plan" {
  name                = "plan-ai-${var.emri}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  os_type             = "Linux"
  sku_name            = var.plan_sku
  tags                = local.tags
}

resource "azurerm_linux_web_app" "app" {
  name                = "app-ai-${var.emri}-${local.prapashtesa}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  service_plan_id     = azurerm_service_plan.plan.id
  https_only          = true
  tags                = local.tags

  # Managed Identity: Azure i jep aplikacionit një "llogari" të vetën, pa fjalëkalim
  identity {
    type = "SystemAssigned"
  }

  site_config {
    always_on     = false # F1 nuk e mbështet
    ftps_state    = "Disabled"
    http2_enabled = true

    application_stack {
      dotnet_version = var.dotnet_version
    }
  }

  # Aplikacioni i lexon këto si variabla ambienti (asnjë sekret këtu: vetëm adresa dhe emri)
  app_settings = {
    FOUNDRY_ENDPOINT = azurerm_cognitive_account.foundry.endpoint
    MODEL_DEPLOYMENT = azurerm_cognitive_deployment.modeli.name
  }
}

# Roli që i lejon Web App të thërrasë modelin (vetëm thirrje; nuk mund të ndryshojë konfigurimin)
resource "azurerm_role_assignment" "app_openai" {
  scope                = azurerm_cognitive_account.foundry.id
  role_definition_name = "Cognitive Services OpenAI User"
  principal_id         = azurerm_linux_web_app.app.identity[0].principal_id
}

# I njëjti rol për ju, që ta provoni modelin nga kompjuteri (az rest) dhe nga Foundry portal
resource "azurerm_role_assignment" "une_openai" {
  scope                = azurerm_cognitive_account.foundry.id
  role_definition_name = "Cognitive Services OpenAI User"
  principal_id         = data.azurerm_client_config.aktuale.object_id
}

# Për të krijuar/ndryshuar gjëra në projekt nga portali
resource "azurerm_role_assignment" "une_ai_user" {
  scope                = azurerm_cognitive_account.foundry.id
  role_definition_name = "Foundry User"
  principal_id         = data.azurerm_client_config.aktuale.object_id
}
