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

    # App Service e thërret /health; nëse aplikacioni nuk përgjigjet, e shënon "jo të shëndetshëm"
    health_check_path                 = "/health"
    health_check_eviction_time_in_min = 2

    application_stack {
      dotnet_version = var.dotnet_version
    }
  }

  # Log-et: i lexoni live me "az webapp log tail" (shih docs/05-demo.md). Ruhen 1 ditë, max 35 MB.
  logs {
    detailed_error_messages = true
    failed_request_tracing  = false

    application_logs {
      file_system_level = "Information"
    }

    http_logs {
      file_system {
        retention_in_days = 1
        retention_in_mb   = 35
      }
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
