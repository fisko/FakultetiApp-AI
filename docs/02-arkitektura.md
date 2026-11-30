# 2. Arkitektura

![Arkitektura](img/arkitektura-foundry.svg)

## 2.1 Si lexohet vizatimi

Kutia e madhe me vijë të ndërprerë është **Resource Group** `rg-ai-<emri>`: "folderi" që i mban të gjitha burimet.
Brenda ka dy pjesë kryesore.

### Web App (e majta)

- Aplikacion .NET 10 në **App Service F1** (falas). Ka një faqe me kuti pyetjeje dhe një endpoint `POST /pyet`.
- Ka **Managed Identity**: Azure i jep aplikacionit një identitet të vetin, si një "llogari shërbimi", **pa fjalëkalim**.
  Aplikacioni kërkon nga Entra ID një token afatshkurtër.

### Foundry (e djathta)

Tri nivele, secili brenda tjetrit:

1. **Foundry resource** (`azurerm_cognitive_account`, `kind = "AIServices"`): shërbimi kryesor, me adresën e vet (endpoint).
   Çelësat janë të çaktivizuar (`local_auth_enabled = false`): hyhet vetëm me Entra ID.
2. **Project** (`azurerm_cognitive_account_project`): hapësira e punës. Këtu ndërtohen më vonë agjentë dhe të dhëna.
3. **Model deployment** (`azurerm_cognitive_deployment`): modeli `gpt-5.4-nano` i vendosur me emrin `asistenti` dhe kapacitet 10K TPM.

## 2.2 Rrjedha e një pyetjeje (numrat në vizatim)

1. **Pyetja**: studenti e shkruan në faqe; shfletuesi e dërgon te `/pyet`.
2. **Token**: Web App, me Managed Identity, merr nga Entra ID një token për Cognitive Services dhe e thërret Foundry.
3. **Roli**: Foundry kontrollon: a ka ky identitet rolin **Cognitive Services OpenAI User**? Roli jepet nga Terraform
   (`azurerm_role_assignment`). Pa rol, përgjigjja është 401/403.
4. **Përgjigja**: modeli gjeneron tekstin dhe aplikacioni e shfaq.

## 2.3 Pse kështu (vendimet e dizajnit)

| Vendimi | Arsyeja |
|---|---|
| Pa API key | nuk ka çfarë të rrjedhë në GitHub apo në log; rotacioni nuk është problem |
| Rol minimal (OpenAI User) | aplikacioni mund vetëm të thërrasë modelin, jo ta fshijë apo ta ndryshojë |
| Kapacitet i ulët (10K TPM) | edhe nëse aplikacioni abuzohet, kostoja kufizohet |
| `max_completion_tokens` në aplikacion | çdo pyetje ka tavan përgjigjeje |
| Web App F1 | falas; mjafton për demo |
| Etiketa `skadon` | data për pastrim automatik të burimeve të harruara |

## 2.4 Çfarë nuk përfshihet (zgjerime të mundshme)

Azure AI Search (kërkim në dokumentet e fakultetit, RAG), agjentë në Foundry, Content Safety të personalizuar, rrjet privat.
Këto shtohen mbi të njëjtin Project.

Vazhdoni te [03-terraform.md](03-terraform.md).
