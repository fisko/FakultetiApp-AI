# 3. Terraform hap pas hapi

Tre folderë; secili është i plotë dhe ndërtohet mbi të mëparshmin. Të gjitha skedarët `.tf` kanë komente shqip.

| Hapi | Folderi | Çfarë shton |
|---|---|---|
| 1 | `hapi-1-foundry` | Resource Group, Foundry resource, Project |
| 2 | `hapi-2-modeli` | + model GPT (deployment) |
| 3 | `hapi-3-webapp` | + Web App, Managed Identity, role, teste |

Skedarët në çdo folder: `providers.tf` (provider-at), `variables.tf` (hyrjet), `main.tf` (burimet), `outputs.tf` (daljet),
`terraform.tfvars.example` (shembulli i vlerave). Hapi-2 ka edhe `model.tf`; hapi-3 ka `webapp.tf` dhe `tests/`.

## 3.1 Hapi 1: Foundry dhe Project

```hcl
resource "azurerm_cognitive_account" "foundry" {
  name                       = "ai-${var.emri}-${local.prapashtesa}"
  kind                       = "AIServices"      # AIServices = Foundry
  sku_name                   = "S0"
  custom_subdomain_name      = "ai-${var.emri}-${local.prapashtesa}"
  project_management_enabled = true              # lejon Project-e
  local_auth_enabled         = false             # pa çelësa API
  identity { type = "SystemAssigned" }
  ...
}

resource "azurerm_cognitive_account_project" "projekti" {
  name                 = "projekti-${var.emri}"
  cognitive_account_id = azurerm_cognitive_account.foundry.id
  ...
}
```

Pikat kryesore:

- `kind = "AIServices"`: pa të, do të krijohej një shërbim i vjetër (p.sh. vetëm Speech).
- `custom_subdomain_name`: i detyrueshëm për Entra ID dhe Project; formon adresën `https://<emri>.cognitiveservices.azure.com`.
  Duhet të jetë unik në botë, prandaj `random_string` si prapashtesë.
- `local_auth_enabled = false`: çaktivizon çelësat. Çdo thirrje kërkon identitet me rol.
- Project-i referon Foundry me `cognitive_account_id`: kjo është varësia (Terraform e krijon Foundry të parin).

## 3.2 Hapi 2: modeli

```hcl
resource "azurerm_cognitive_deployment" "modeli" {
  name                 = var.modeli_deployment   # "asistenti"
  cognitive_account_id = azurerm_cognitive_account.foundry.id

  model {
    format  = "OpenAI"
    name    = var.modeli_emri        # gpt-5.4-nano
    version = var.modeli_versioni    # 2026-03-17
  }

  sku {
    name     = "GlobalStandard"
    capacity = var.modeli_kapaciteti # 10 = 10K TPM
  }
}
```

- `name` i deployment-it është emri që përdor aplikacioni, jo domosdo emri i modelit. Kështu mund ta ndërroni modelin pa ndryshuar kodin.
- `capacity` është kufiri i kostos dhe i shpejtësisë. Variabla ka `validation` (1-50) që ndalon gabimet para se të krijohet diçka.
- Modelet **dalin nga përdorimi**. Gjatë ndërtimit, `gpt-4o-mini` na dha gabimin `ServiceModelDeprecating`:
  Azure nuk lejon deployment të ri me modele që po heqen. Kontrolloni listën aktuale (shih 04-demo, hapi 2).

## 3.3 Hapi 3: Web App, identiteti dhe rolet

```hcl
resource "azurerm_linux_web_app" "app" {
  identity { type = "SystemAssigned" }          # Managed Identity
  app_settings = {
    FOUNDRY_ENDPOINT = azurerm_cognitive_account.foundry.endpoint
    MODEL_DEPLOYMENT = azurerm_cognitive_deployment.modeli.name
  }
  ...
}

resource "azurerm_role_assignment" "app_openai" {
  scope                = azurerm_cognitive_account.foundry.id
  role_definition_name = "Cognitive Services OpenAI User"
  principal_id         = azurerm_linux_web_app.app.identity[0].principal_id
}
```

- Në `app_settings` nuk ka sekret: vetëm adresa dhe emri i deployment-it.
- `principal_id` është identiteti i Web App; Azure e krijon vetëm pasi krijohet aplikacioni, prandaj Terraform i rendit automatikisht.
- Rolet për **ju** (`une_openai`, `une_ai_user`) ju lejojnë ta provoni modelin nga kompjuteri dhe të punoni në portal.
  Roli `Foundry User` quhej më parë `Azure AI User`: Microsoft i riemëron rolet, kështu që mesazhi "could not find role" nënkupton emër të vjetër.

## 3.4 Testet (hapi-3)

`tests/themelore.tftest.hcl` përdor `mock_provider`: asgjë nuk krijohet në Azure. Kontrollon emrin e grupit, që çelësat janë të
çaktivizuar, që Web App është vetëm HTTPS dhe që vlerat e këqija refuzohen.

```powershell
cd hapi-3-webapp
terraform init -backend=false
terraform test
```

## 3.5 Aplikacioni (`app/`)

`Program.cs` merr token me `DefaultAzureCredential` (Managed Identity në Azure, `az login` lokalisht) dhe thërret
`POST {endpoint}/openai/deployments/{deployment}/chat/completions`. Prompt-i i sistemit e detyron përgjigjen shqip. Pyetja
kufizohet në 500 shkronja dhe përgjigja në 1500 tokena.

Vazhdoni te [04-demo.md](04-demo.md).
