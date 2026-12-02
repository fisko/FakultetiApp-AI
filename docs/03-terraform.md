# 3. Terraform hap pas hapi

> **Qëllimi i kapitullit:** të kuptoni çdo burim Terraform, pse është shkruar kështu, dhe si krahasohet me Azure CLI.
> Hapni skedarët `.tf` krahas këtij dokumenti: çdo rresht i rëndësishëm ka koment shqip.

## 3.1 Organizimi i folderëve

Tre folderë. Secili është **i plotë më vete** dhe shton diçka mbi të mëparshmin:

| Hapi | Folderi | Çfarë shton | Burime |
|---|---|---|---|
| 1 | `hapi-1-foundry` | Foundry resource, Project (në grupin ekzistues `rg-<emri>`) | 3 |
| 2 | `hapi-2-modeli` | + model deployment | 4 |
| 3 | `hapi-3-webapp` | + App Service Plan, Web App, 3 role, teste | 9 |

> Grupi `rg-<emri>` **ekziston** (e krijoi profesori, dhe ju keni leje vetëm aty). Terraform e **lexon** me `data`, nuk e
> krijon. Prandaj `terraform destroy` fshin vetëm burimet AI; grupi dhe burimet e mësimeve të kaluara mbeten.
> Grupi është në East US, ndërsa burimet AI shkojnë në `swedencentral`: kjo lejohet.

Skedarët në çdo folder ndjekin të njëjtën ndarje si në mësimin e kaluar:

| Skedari | Përmbajtja | Analogjia |
|---|---|---|
| `providers.tf` | cilët provider-a dhe versione | `using` / `import` |
| `variables.tf` | hyrjet, me përshkrim dhe validim | parametrat e një funksioni |
| `main.tf` | RG, Foundry, Project | trupi i funksionit |
| `model.tf` | deployment-i i modelit (hapi 2+) | |
| `webapp.tf` | plan, Web App, role (hapi 3) | |
| `outputs.tf` | vlerat që shfaqen pas `apply` | `return` |
| `terraform.tfvars.example` | shembull vlerash; e kopjoni te `terraform.tfvars` | konfigurimi |
| `tests/` | teste pa Azure (hapi 3) | unit tests |

> Pse tre folderë dhe jo një? Që ta ndërtoni **gradualisht** dhe të shihni çfarë shton çdo hap në `plan`.
> Në një projekt real do të kishit vetëm një (ose module, si te mësimi 3, hapi 7).

## 3.2 Grafi i varësive

Terraform e lexon kodin dhe ndërton vetë një graf: çfarë duhet krijuar para çfarë. Nuk e shkruajmë renditjen ne.

```mermaid
flowchart LR
    RND[random_string<br/>prapashtesa] --> AI
    RG[data.azurerm_resource_group<br/>rg-emri, ekzistues] --> AI[azurerm_cognitive_account<br/>Foundry]
    AI --> PRJ[azurerm_cognitive_account_project<br/>Project]
    AI --> DEP[azurerm_cognitive_deployment<br/>asistenti]
    RG --> PLAN[azurerm_service_plan<br/>F1]
    PLAN --> APP[azurerm_linux_web_app<br/>Web App + MI]
    AI -- endpoint --> APP
    DEP -- emri --> APP
    APP -- principal_id --> R1[role: app_openai]
    AI -- scope --> R1
    AI --> R2[role: une_openai]
    AI --> R3[role: une_ai_user]
```

Si e di Terraform? Nga **referencat**. Për shembull, `azurerm_cognitive_account.foundry.endpoint` brenda Web App do të thotë:
"Web App ka nevojë për endpoint-in e Foundry, prandaj Foundry krijohet i pari". Burimet pa varësi mes tyre
(p.sh. Project dhe App Service Plan) krijohen **paralelisht**, dhe kjo e shpejton `apply`.

Provojeni vetë: `terraform graph | Out-File graf.dot`, pastaj hapeni te https://dreampuf.github.io/GraphvizOnline.

## 3.3 Hapi 1: Foundry resource dhe Project

```hcl
data "azurerm_resource_group" "rg" {       # "data" = LEXO diçka që ekziston, mos e krijo
  name = "rg-${var.emri}"
}

resource "random_string" "suffix" {
  length  = 5
  upper   = false
  special = false
}

resource "azurerm_cognitive_account" "foundry" {
  name                       = "ai-${var.emri}-${local.prapashtesa}"
  kind                       = "AIServices"      # AIServices = Foundry
  sku_name                   = "S0"              # pay-as-you-go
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

Rresht pas rreshti:

| Argumenti | Çfarë bën | Çfarë ndodh pa të |
|---|---|---|
| `data "azurerm_resource_group"` | lexon grupin tuaj ekzistues; `destroy` nuk e prek | me `resource` Terraform do të provonte ta krijonte: `AuthorizationFailed` (s'keni leje në nivel subscription) |
| `kind = "AIServices"` | krijon Foundry (shërbimi i ri, me modele dhe projekte) | `kind = "OpenAI"` krijon shërbimin e vjetër Azure OpenAI, pa projekte |
| `sku_name = "S0"` | niveli standard, pagesë sipas përdorimit | nuk ka nivel falas për AIServices |
| `custom_subdomain_name` | adresa `https://<emri>.cognitiveservices.azure.com` | Entra ID dhe projektet **nuk funksionojnë** pa të |
| `random_string` | 5 shkronja të rastit; emri duhet të jetë **unik në botë** | `CustomSubDomainNameNotUnique` nëse dy studentë zgjedhin të njëjtin emër |
| `project_management_enabled` | lejon `azurerm_cognitive_account_project` | Project-i dështon |
| `local_auth_enabled = false` | çaktivizon çelësat API | çelësat janë aktivë dhe mund të rrjedhin |
| `identity { SystemAssigned }` | Foundry merr identitet të vetin | nuk mund të lidhet më vonë me AI Search / Storage pa çelësa |

> `random_string` ruhet në **state**. Prandaj prapashtesa nuk ndryshon në `apply` të dytë. Nëse e fshini state-in,
> merrni prapashtesë të re dhe Terraform krijon burime të reja.

## 3.4 Hapi 2: modeli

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
    capacity = var.modeli_kapaciteti # 2 = 2K TPM
  }
}
```

| Argumenti | Shpjegimi |
|---|---|
| `name` | emri që përdor aplikacioni (`MODEL_DEPLOYMENT`). **Nuk** është emri i modelit, kështu që mund ta ndërroni modelin pa ndryshuar kodin. |
| `model.format` | ofruesi i modelit në katalog (`OpenAI`, ose p.sh. `Microsoft`, `Meta`, `DeepSeek`) |
| `model.version` | fikson sjelljen. Pa version të fiksuar, modeli mund të ndryshojë nën ju. |
| `sku.name` | `GlobalStandard` = trafik i shpërndarë globalisht, kuotë më e lartë, pa kosto fikse. `Standard` = vetëm në rajonin tuaj. `ProvisionedManaged` = kapacitet i rezervuar, **shumë i shtrenjtë**. **Në këtë mësim përdorni VETËM `GlobalStandard`.** |
| `sku.capacity` | njësi prej 1000 TPM; edhe kufiri i kostos për minutë. Parazgjedhja 2, maksimumi 5 (subscription-i është i përbashkët) |

**Validimi** në `variables.tf` e ndalon gabimin *para* se të prekë Azure:

```hcl
validation {
  condition     = var.modeli_kapaciteti >= 1 && var.modeli_kapaciteti <= 5
  error_message = "Për mësim lejohen vetëm 1-5 (mijë TPM)."
}
```

> **Modelet dalin nga përdorimi.** Gjatë ndërtimit të këtij mësimi, `gpt-4o-mini` dha gabimin `ServiceModelDeprecating`:
> Azure nuk lejon deployment-e të reja për modele që po hiqen. Kontrolloni listën aktuale para se të zgjidhni
> (komanda te [05-demo.md](05-demo.md#52-hapi-2-modeli)).

## 3.5 Hapi 3: Web App, identiteti dhe rolet

```hcl
resource "azurerm_linux_web_app" "app" {
  https_only = true
  identity { type = "SystemAssigned" }            # Managed Identity

  site_config {
    ftps_state        = "Disabled"
    http2_enabled     = true
    health_check_path = "/health"                 # Azure e kontrollon aplikacionin
    application_stack { dotnet_version = "10.0" }
  }

  logs { application_logs { file_system_level = "Information" } ... }

  app_settings = {
    FOUNDRY_ENDPOINT = azurerm_cognitive_account.foundry.endpoint
    MODEL_DEPLOYMENT = azurerm_cognitive_deployment.modeli.name
  }
}

resource "azurerm_role_assignment" "app_openai" {
  scope                = azurerm_cognitive_account.foundry.id
  role_definition_name = "Cognitive Services OpenAI User"
  principal_id         = azurerm_linux_web_app.app.identity[0].principal_id
}
```

| Pjesa | Shpjegimi |
|---|---|
| `identity { SystemAssigned }` | Azure krijon një identitet në Entra ID, të lidhur me këtë Web App. Kur fshihet Web App, fshihet edhe identiteti. |
| `identity[0].principal_id` | ID-ja e këtij identiteti. Ekziston vetëm **pasi** krijohet Web App, prandaj roli krijohet pas saj. |
| `app_settings` | bëhen variabla ambienti; `Program.cs` i lexon me `app.Configuration["FOUNDRY_ENDPOINT"]`. Nuk ka sekret. |
| `health_check_path` | App Service e thërret `/health` çdo minutë. Nëse dështon, instanca shënohet jo e shëndetshme. |
| `logs` | aktivizon log-et e aplikacionit dhe HTTP; i lexoni me `az webapp log tail`. |
| `scope` i rolit | roli vlen vetëm për këtë Foundry |

Rolet për **ju** (`une_openai`, `une_ai_user`) përdorin `data "azurerm_client_config" "aktuale"`, që kthen identitetin me të
cilin po ekzekutoni Terraform (llogarinë tuaj të `az login`). Kështu mund ta provoni modelin nga terminali dhe nga portali.

> Microsoft i riemëron rolet herë pas here. `Foundry User` quhej më parë `Azure AI User`. Gabimi
> `could not find role` zakonisht do të thotë emër i vjetër. Kontrolloni me
> `az role definition list --query "[?contains(roleName,'Foundry')].roleName" -o tsv`.

## 3.6 Outputs

Pas `apply` Terraform shfaq:

| Output | Përdorimi |
|---|---|
| `app_url` | hapeni në shfletues |
| `foundry_endpoint` | për `az rest` (05-demo, hapi 4) |
| `deploy_komanda` | komanda e gatshme për të publikuar aplikacionin, kopjojeni dhe ekzekutojeni |
| `portali` | adresa e Foundry portal (https://ai.azure.com) |
| `resource_group`, `app_emri`, `foundry_emri`, `projekti`, `modeli_deployment` | për portal dhe CLI |

Lexoni një output në çdo kohë: `terraform output -raw app_url`.

## 3.7 Testet (hapi 3)

`tests/themelore.tftest.hcl` përdor `mock_provider`, kështu që **asgjë nuk krijohet në Azure** dhe testet zgjasin disa sekonda.
Kontrollojnë rregullat që nuk duhet t'i shkelim kurrë:

| Testi | Çfarë kontrollon |
|---|---|
| `emrat_dhe_siguria` | grupi `rg-<emri>`; çelësat të çaktivizuar; `kind = AIServices`; vetëm HTTPS; roli minimal; asnjë `key/secret/password` te `app_settings`; health check; modeli `GlobalStandard` me kapacitet ≤ 5 |
| `kapaciteti_i_larte_refuzohet` | `modeli_kapaciteti = 10` refuzohet nga validimi (maks. 5) |
| `emri_i_keq_refuzohet` | `emri = "Emri Keq"` refuzohet |

```powershell
cd hapi-3-webapp
terraform init -backend=false
terraform test
```

Të njëjtat teste ekzekutohen automatikisht në GitHub Actions në çdo push (`.github/workflows/terraform.yml`), bashkë me
`fmt`, `validate` dhe Checkov (skanim sigurie).

## 3.8 CLI kundrejt Terraform

E njëjta infrastrukturë është shkruar edhe me Azure CLI te [`scripts/krahasim-cli.ps1`](../scripts/krahasim-cli.ps1).
Krahasojini krah për krah:

| Hapi | Azure CLI | Terraform |
|---|---|---|
| Foundry | `az cognitiveservices account create --kind AIServices --custom-domain ... --allow-project-management` | `azurerm_cognitive_account` |
| Pa çelësa | `az resource update --set properties.disableLocalAuth=true` (nuk ka parametër të veçantë) | `local_auth_enabled = false` |
| Project | `az cognitiveservices account project create` | `azurerm_cognitive_account_project` |
| Modeli | `az cognitiveservices account deployment create --model-name ... --sku-capacity 2` | `azurerm_cognitive_deployment` |
| Web App | `az appservice plan create` + `az webapp create` + `az webapp update` + `az webapp config set` | `azurerm_service_plan` + `azurerm_linux_web_app` |
| Identiteti | `az webapp identity assign` → merrni `principalId` me dorë | `identity { type = "SystemAssigned" }` |
| Roli | `az role assignment create --assignee-object-id $pid ...` | `azurerm_role_assignment` me referencë |

Dallimet thelbësore:

| | Azure CLI (skript) | Terraform |
|---|---|---|
| **Stili** | *imperativ*: "bëj këtë, pastaj atë" | *deklarativ*: "dua këtë gjendje" |
| **Renditja** | e shkruani ju; gabim në renditje = dështim | e llogarit Terraform nga referencat |
| **Ekzekutimi i dytë** | krijon burime **të reja** (prapashtesë e re) ose dështon | "No changes" |
| **Ndryshimi** | shkruani komandë të re (`update`) | ndryshoni një rresht dhe bëni `apply` |
| **Fshirja** | me dorë, një nga një, dhe `purge` për Foundry (`az group delete` do të fshinte edhe mësimet e tjera!) | `terraform destroy` (saktësisht atë që krijoi) |
| **Parashikimi** | nuk ka; ndryshimi ndodh menjëherë | `plan` tregon çfarë do të ndodhë |
| **Gabimi në mes** | skripti ndalon; gjysma e burimeve mbetet; duhet pastruar me dorë | `apply` i dytë vazhdon nga ku mbeti |
| **Testet** | të vështira | `terraform test` me mock |
| **Kur është më i mirë** | detyra një herëshe, eksplorim, diagnostikim | infrastrukturë që jeton, ndryshon dhe ndahet në ekip |

> Gjatë përgatitjes së këtij mësimi, skripti CLI u ndal në mes (hapi i identitetit). Burimet e krijuara mbetën dhe
> hapat e fundit u bënë me dorë. Me Terraform, një `apply` i dytë do ta kishte përfunduar vetë. Ky është ndryshimi në praktikë.

## 3.9 Aplikacioni (`app/`)

Kodi i aplikacionit shpjegohet në detaj te [04-aplikacioni.md](04-aplikacioni.md).

## 3.10 Kontrolloni veten

1. Pse `custom_subdomain_name` është i detyrueshëm këtu?
2. Çfarë ndodh nëse fshini `terraform.tfstate` dhe bëni `apply`?
3. Pse `azurerm_role_assignment.app_openai` krijohet pas Web App, edhe pse në skedar mund ta vendosni para saj?
4. Çfarë do t'ju duhej të shkruani në skriptin CLI për ta ndryshuar kapacitetin nga 2 në 3? Po në Terraform?

Vazhdoni te [04-aplikacioni.md](04-aplikacioni.md).
