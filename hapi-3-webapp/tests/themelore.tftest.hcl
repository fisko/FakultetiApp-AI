# Testet punojnë PA Azure (mock_provider): asgjë nuk krijohet. Ekzekutimi:
#   terraform init -backend=false   pastaj   terraform test

mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      tenant_id       = "00000000-0000-0000-0000-000000000000"
      object_id       = "00000000-0000-0000-0000-000000000001"
      subscription_id = "00000000-0000-0000-0000-000000000002"
    }
  }
}

variables {
  subscription_id = "00000000-0000-0000-0000-000000000002"
  emri            = "test"
}

run "emrat_dhe_siguria" {
  command = plan

  assert {
    condition     = data.azurerm_resource_group.rg.name == "rg-test"
    error_message = "Grupi duhet të jetë rg-<emri> (grupi ekzistues i studentit)."
  }

  assert {
    condition     = azurerm_cognitive_account.foundry.local_auth_enabled == false
    error_message = "Çelësat (API keys) duhet të jenë të çaktivizuar: vetëm Entra ID."
  }

  assert {
    condition     = azurerm_cognitive_account.foundry.kind == "AIServices"
    error_message = "Foundry është kind = AIServices."
  }

  assert {
    condition     = azurerm_linux_web_app.app.https_only == true
    error_message = "Web App duhet të jetë vetëm HTTPS."
  }

  # Least privilege: aplikacioni vetëm thërret modelin, nuk e menaxhon
  assert {
    condition     = azurerm_role_assignment.app_openai.role_definition_name == "Cognitive Services OpenAI User"
    error_message = "Web App duhet të ketë vetëm rolin 'Cognitive Services OpenAI User'."
  }

  # Asnjë sekret në app_settings: vetëm adresa dhe emri i deployment-it
  assert {
    condition     = length([for k in keys(azurerm_linux_web_app.app.app_settings) : k if can(regex("(?i)key|secret|password", k))]) == 0
    error_message = "app_settings nuk duhet të përmbajë çelësa apo fjalëkalime."
  }

  # Kosto e kufizuar: vetëm GlobalStandard (pa kosto fikse) dhe kapacitet i vogël
  assert {
    condition     = azurerm_cognitive_deployment.modeli.sku[0].name == "GlobalStandard" && azurerm_cognitive_deployment.modeli.sku[0].capacity <= 5
    error_message = "Modeli duhet të jetë GlobalStandard me kapacitet <= 5 (mijë TPM)."
  }

  assert {
    condition     = azurerm_linux_web_app.app.site_config[0].health_check_path == "/health"
    error_message = "Web App duhet të ketë health check te /health."
  }
}

run "kapaciteti_i_larte_refuzohet" {
  command = plan

  variables {
    modeli_kapaciteti = 10
  }

  expect_failures = [var.modeli_kapaciteti]
}

run "emri_i_keq_refuzohet" {
  command = plan

  variables {
    emri = "Emri Keq"
  }

  expect_failures = [var.emri]
}
