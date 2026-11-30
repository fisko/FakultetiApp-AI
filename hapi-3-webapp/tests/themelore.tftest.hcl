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
    condition     = azurerm_resource_group.rg.name == "rg-ai-test"
    error_message = "Grupi duhet të quhet rg-ai-<emri>."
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
}

run "kapaciteti_i_larte_refuzohet" {
  command = plan

  variables {
    modeli_kapaciteti = 500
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
