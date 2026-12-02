# Për profesorin (shënime private)

## ⚠️ Para orës: bllokimi `715-123420`

Gjatë përgatitjes, deployment-et e modelit GPT dështuan me:

```text
715-123420: Our system has detected this request as unusual activity for your account
```

Është *Real-Time Fraud Protection* e Azure. Nuk lidhet me kodin, kuotën apo RBAC. Ndodhi kur bëra dy `apply`
paralelisht (dy deployment-e GPT njëkohësisht), dhe një provë e vetme më vonë dështoi përsëri. Me 6 studentë që bëjnë
`apply` në të njëjtën minutë, ka gjasa të ndodhë përsëri.

**Çfarë të bëni (para orës):** Azure Portal → **Help + support → Create a support request**:

- Issue type: *Technical*. Service: *Azure OpenAI / Foundry*. Problem: *Model deployment*.
- Jepni: subscription `9f0f210c-952d-4f87-a34a-0f7c1f6a3dcb`, rajoni `swedencentral`, kodi `715-123420`,
  emri i burimit dhe ora e gabimit.
- Kërkoni: *allow-list the subscription for model deployments; used for university teaching (6 students)*.

Përgjigjja zakonisht vjen brenda 1-3 ditësh pune. **Mos e riprovoni shpesh**, sepse përsëritjet e zgjasin bllokimin.

**Plan B gjatë orës:** ju bëni një deployment të vetëm (hapi-2) dhe studentët bëjnë hapi-1 + playground në portal,
ose studentët krijojnë web app-et (hapi-3) duke përdorur Foundry tuaj. Mos lejoni që të gjithë të bëjnë `apply` njëkohësisht;
ndajini në grupe me 1-2 minuta diferencë.

## Çfarë është verifikuar realisht

| Çfarë | Rezultati |
|---|---|
| `terraform apply` hapi-3 (`rg-ai-fisnik`, swedencentral) | 10 burime (versioni i vjetër, që krijonte grupin); re-plan *No changes* |
| `terraform destroy` | 10 burime; Foundry u spastrua automatikisht (`list-deleted` bosh) |
| `terraform plan` hapi-3 me grupin ekzistues `rg-fisnik` | lexon grupin (`data`), **9 to add** në swedencentral |
| `apply` + `destroy` real në `rg-fisnik` (2.12.) | Foundry, Project, Plan F1, 2 role u krijuan; `destroy` i fshiu, **grupi mbeti**, `list-deleted` bosh. Modeli ra në 715 (jo nga kodi). U gjet dhe u rregullua `409 RequestConflict` (Project + modeli njëkohësisht → `depends_on`) |
| Kapaciteti | parazgjedhje 2K TPM, validim maks. 5K, vetëm `GlobalStandard` (testi e kontrollon); `max_completion_tokens = 800` |
| `Program.cs` i ri (gabimet, tokenat, koha) | live me Managed Identity: përgjigje shqip, 72+51=123 tokena, 3408 ms |
| `health_check_path`, `logs{}` te `webapp.tf` | apply i veçantë në Azure; re-plan *No changes*; `/health` aktiv |
| `scripts/krahasim-cli.ps1` | të gjithë hapat u ekzekutuan; hapi i identitetit u rregullua dhe u provua veçmas |
| `scripts/deploy-app.ps1` | punon në PowerShell 5.1 |
| `terraform test` (mock) | 3/3; `validate` për hapi-1/2/3 |
| GitHub Actions | fmt, validate, test, Checkov: jeshil |

## Çfarë NUK është provuar

- `apply` i veçuar i hapi-1 dhe hapi-2 (vetëm `validate`; hapi-2 dështoi nga 715, jo nga kodi).
- `apply` i plotë i hapi-3 **me** ndryshimet e fundit (u bllokua nga 715; pjesa e Web App u provua veçmas).
- `krahasim-cli.ps1` nga fillimi në fund pas rregullimit.
- Një student i vërtetë nga e para (lejet, kuota, 715).
- App Service Plan F1 në swedencentral brenda grupit ekzistues (East US) të një studenti.

## Kostot dhe rreziqet

- F1 falas. `gpt-5.4-nano` paguhet për token: gjithë prova e mësimit kushtoi qindarka.
- Aplikacioni është publik pa login: kushdo me URL mund të shpenzojë tokena. Kapaciteti 2K TPM (validimi lejon maks. 5K) e kufizon.
  Kërkojuni studentëve `terraform destroy` pas dorëzimit, ose vendosni `skadon`.
- Kuota GlobalStandard ndahet në nivel subscription. 6 studentë × 2K TPM (maks. 5K) janë shumë brenda kufirit. Vetëm GlobalStandard; testi e kontrollon.
- Checkov: gjetje për auth, private endpoint, CMK; të pranuara me `soft_fail`.

## Gjëra që ndryshojnë me kohën

- Modelet dalin nga përdorimi (`gpt-4o-mini` → `ServiceModelDeprecating`). Para orës:
  `az cognitiveservices model list -l swedencentral --query "[?model.name=='gpt-5.4-nano']" -o table`.
- Rolet riemërohen (`Azure AI User` → `Foundry User`).
- `az` kalon nganjëherë në tenant tjetër: `az account set -s <subscription>`.
- `az group delete` **nuk** bën purge të Foundry, dhe këtu do të fshinte edhe mësimet e tjera: mos e përdorni.
  Skripti CLI shfaq në fund komandat e sakta të fshirjes (përfshirë `purge`).

## Lejet e studentëve

Studentët kanë vetëm **Contributor + User Access Administrator + Key Vault Administrator** në `rg-<emri>` (subscription-i
ynë). Prandaj Terraform **nuk** krijon grup: e lexon `rg-<emri>` me `data "azurerm_resource_group"`. User Access
Administrator mjafton për 3 role assignments. Burimet AI vendosen në `swedencentral` brenda grupit në East US.

- `rg-ardian` mungonte (ishte fshirë); u rikrijua në eastus me të tre rolet. Burimet e tij të mësimit 2 nuk ekzistojnë më.
- Kontroll i shpejtë: `az role assignment list -g rg-<emri> -o table`.

## Mesazh për studentët (shembull)

> Mësimi 4 është gati: https://github.com/fisko/FakultetiApp-AI. Lexoni docs 01-04 para orës (rreth 1.5 orë).
> Në orë bëjmë demon (05). Ushtrimet (06) i dorëzoni brenda javës. **Mos bëni `apply` para orës**; e bëjmë bashkë dhe në grupe,
> për shkak të një kufizimi të Azure. Në fund të punës: `terraform destroy`.

## Ide për vazhdim

RAG me Azure AI Search, agjentë në Foundry, vlerësim modelesh (*evaluations*), Content Safety i personalizuar,
Application Insights, App Service Authentication, `dev`/`prod` me tfvars si te mësimi 3.

## Mbetjet nga mësimet e mëparshme

Ndalo PostgreSQL, rrotullo fjalëkalimet DB dhe çelësin e Storage, ktheji planet B1 në F1, hiqi rolet e përkohshme KV;
Ardian/Arjeta/Clirim të rinisin Actions; Faton të bëjë setup-in përsëri.
