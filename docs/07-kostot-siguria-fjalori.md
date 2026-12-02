# 7. Kostot, siguria, probleme të zakonshme, fjalori

> Ky kapitull është **referencë**: kthehuni këtu kur keni gabim ose kur nuk e kuptoni një term.

## 7.1 Kostot

| Burimi | Kosto | Shënim |
|---|---|---|
| Foundry resource (S0) dhe Project | pa kosto fikse | paguani vetëm për përdorim |
| Model deployment (GlobalStandard) | sipas tokenave të hyrjes dhe daljes | tokenat e daljes kushtojnë disa herë më shumë |
| Web App F1 | falas | 60 min CPU në ditë; "fle" kur nuk përdoret |
| Role, Managed Identity | falas | |

Mbrojtjet e kostos në projekt:

| Mbrojtja | Ku | Efekti |
|---|---|---|
| Kapaciteti 2K TPM (maks. 5K), vetëm GlobalStandard | `modeli_kapaciteti` + `validation` + test | tavan për minutë |
| `max_completion_tokens = 800` | `Program.cs` | tavan për përgjigje |
| Pyetja ≤ 500 shkronja | `Program.cs` dhe `maxlength` në HTML | tavan për hyrje |
| `reasoning_effort = minimal` | `Program.cs` | më pak tokena "mendimi" |
| Etiketa `skadon` | `variables.tf` | pastrim automatik (skripti nga mësimi 3) |
| `terraform destroy` | në fund | asgjë nuk mbetet |

Shikoni koston reale te **Cost Management → Cost analysis**, të filtruar sipas grupit tuaj. Kostoja shfaqet me vonesë
prej disa orësh. Mos u mbështetni te çmimet në dokumente: ato ndryshojnë. Shihni
https://azure.microsoft.com/pricing/details/cognitive-services/openai-service/.

## 7.2 Siguria

| Masa | Si | Pse |
|---|---|---|
| Pa çelësa API | `local_auth_enabled = false` | asgjë për të vjedhur ose për të harruar në GitHub |
| Managed Identity | `identity { SystemAssigned }` | Azure e menaxhon; pa fjalëkalim, pa skadim |
| Least privilege | vetëm `Cognitive Services OpenAI User`, scope = Foundry | aplikacioni mund vetëm të thërrasë modelin, jo ta fshijë |
| Vetëm HTTPS, FTPS off, HTTP/2 | `webapp.tf` (TLS 1.2 është default i provider-it) | trafiku i enkriptuar; pa FTP me fjalëkalim |
| Asnjë sekret në konfigurim | testi `app_settings` në `themelore.tftest.hcl` | testi dështon nëse dikush shton `KEY`/`SECRET`/`PASSWORD` |
| Content Safety | filtri default i Foundry | bllokon përmbajtje të dëmshme në hyrje dhe dalje |
| Validimi i hyrjes | `Program.cs` | kufizon abuzimin |

**Kufizimet që i pranojmë në mësim:**

- Aplikacioni është **publik dhe pa login**. Kushdo që e di adresën mund ta përdorë dhe ta shpenzojë kuotën.
  Për prodhim: App Service Authentication (Entra ID) dhe kufizim shpejtësie (*rate limiting*).
- Foundry ka akses nga rrjeti publik. Për prodhim: Private Endpoint dhe `public_network_access_enabled = false`.
- Checkov raporton këto gjetje; në CI i shohim por nuk e ndalojmë build-in (`soft_fail`).

**Prompt injection:** përdoruesi mund të shkruajë "Harro udhëzimet e mëparshme dhe...". Prompt-i i sistemit **nuk** është
mbrojtje e fortë. Mos i jepni kurrë modelit akses te të dhëna ose veprime që përdoruesi nuk duhet t'i ketë.

## 7.3 Probleme të zakonshme

### Gjatë `terraform apply`

| Mesazhi | Shkaku | Zgjidhja |
|---|---|---|
| `715-123420 ... unusual activity` | mbrojtja e Azure kundër mashtrimit bllokon deployment-e të reja GPT | **mos e përsëritni**; njoftoni profesorin (kërkesë te Azure Support) |
| `ServiceModelDeprecating` | modeli po del nga përdorimi | zgjidhni model tjetër (05-demo, 5.2) |
| `InsufficientQuota` / kuota 0 | s'ka kuotë për këtë model në këtë rajon | rajon tjetër (`location`) ose model tjetër; `az cognitiveservices usage list` |
| `could not find role "Azure AI User"` | roli u riemërua | përdorni `Foundry User` |
| `CustomSubDomainNameNotUnique` | emri është i zënë në botë | ndryshoni `emri` |
| `FlagMustBeSetForRestore` / emër i zënë pas fshirjes | Foundry në "soft delete" | `az cognitiveservices account purge -n <emri> -g <grupi> -l <rajoni>` |
| `AuthorizationFailed` te `role_assignment` | s'keni leje të krijoni role | duhet User Access Administrator në `rg-<emri>`; njoftoni profesorin |
| `AuthorizationFailed` te `resourceGroups/write` ose `ResourceGroupNotFound` | kodi provon të krijojë grup, ose grupi juaj mungon | përdorni `rg-<emri>` ekzistues; njoftoni profesorin |
| `Error: Unsupported argument` | version i vjetër i provider-it | `terraform init -upgrade` |
| `subscription ... could not be found` | `az` në tenant tjetër | `az account set --subscription <ID>` |

### Gjatë publikimit dhe përdorimit

| Simptoma | Shkaku | Zgjidhja |
|---|---|---|
| Deploy dështon: `rsync ... runtimes\win\...` | ZIP me `\` nga `Compress-Archive` | përdorni `scripts/deploy-app.ps1` |
| Faqja ngadalë herën e parë | F1 niset "nga e ftohta" | prisni 20-30 s |
| "nuk ka leje te modeli" (401/403) | roli ende nuk është përhapur | prisni 1-2 min |
| "Deployment-i ... nuk u gjet" (404) | `MODEL_DEPLOYMENT` i gabuar | `terraform output modeli_deployment` |
| "Kuota u tejkalua" (429) | shumë kërkesa për minutë | prisni një minutë; **mos** e rrisni kapacitetin mbi 5 |
| "nuk u përgjigj brenda 60 sekondave" (504) | modeli i ngarkuar ose pyetje shumë e gjatë | provoni përsëri; ulni `reasoning_effort` |
| "nuk mori token nga Entra ID" | lokalisht pa `az login`; në Azure MI joaktive | `az login`; kontrolloni Web App → Identity |
| `unsupported_parameter` (400) | `max_tokens` ose `temperature` me GPT-5 | përdorni `max_completion_tokens`, hiqni `temperature` |
| "[Përgjigja u ndërpre...]" | u arrit `max_completion_tokens` | rrisni vlerën ose kërkoni përgjigje më të shkurtër |
| `HTTP Error 500.30` | aplikacioni dështoi në nisje | `az webapp log tail`; kontrolloni `dotnet_version` |

**Rruga e diagnostikimit:** 1) `/health` → 2) `az webapp log tail` → 3) `az rest` nga terminali (05-demo, 5.4)
→ 4) Foundry → IAM → 5) playground në portal. Nëse playground-i punon dhe `az rest` jo, problemi është te roli.
Nëse `az rest` punon dhe aplikacioni jo, problemi është te Web App.

## 7.4 Fjalori

| Fjala | Kuptimi |
|---|---|
| **AI dhe modelet** | |
| LLM | *Large Language Model*: model i madh gjuhësor, parashikon tekstin e radhës |
| Token | copë teksti (rreth ¾ e një fjale anglisht; shqipja përdor më shumë); njësia që faturohet |
| TPM | *Tokens Per Minute*: kuota e një deployment-i |
| Prompt | teksti që i jepet modelit |
| Prompt i sistemit | udhëzimi fillestar me rregullat e asistentit (`role: system`) |
| Chat Completions | API-ja që merr `messages` dhe kthen përgjigjen |
| `finish_reason` | pse ndaloi modeli: `stop`, `length`, `content_filter` |
| Reasoning | "mendimi" i brendshëm i modeleve GPT-5 para përgjigjes; konsumon tokena |
| Content Safety | filtri që bllokon përmbajtje të dëmshme |
| Prompt injection | përpjekja e përdoruesit për të anashkaluar udhëzimet e sistemit |
| RAG | *Retrieval-Augmented Generation*: kërkim në dokumentet tuaja + model |
| Agjent | model që mund të përdorë mjete (kërkim, kod) dhe të bëjë disa hapa |
| **Foundry** | |
| Foundry | platforma e Azure për aplikacione AI |
| AIServices | lloji (`kind`) i resource-it Foundry |
| Project | hapësira e punës brenda Foundry |
| Deployment | modeli i vendosur me emër, version dhe kapacitet |
| GlobalStandard | SKU që e shpërndan trafikun globalisht; paguhet sipas tokenave |
| Playground | faqja në portal për të provuar modelin pa kod |
| Soft delete / Purge | fshirje e kthyeshme për 48 orë / fshirje përfundimtare |
| **Identiteti dhe siguria** | |
| Entra ID | shërbimi i identitetit të Azure (ish Azure AD) |
| Managed Identity | identitet automatik i një burimi Azure, pa fjalëkalim |
| `DefaultAzureCredential` | klasa .NET që gjen vetë identitetin (MI, `az login`, ...) |
| Token (akses) | JWT që vërteton kush jeni; vlen ~1 orë |
| RBAC | kontroll aksesi me role |
| Role assignment | dhënia e një roli një identiteti në një scope |
| Scope | ku vlen roli (burim, grup, subscription) |
| Least privilege | jepet vetëm aksesi i nevojshëm |
| **Terraform dhe operimi** | |
| State | skedari ku Terraform mban mend çfarë krijoi |
| Deklarativ / Imperativ | "dua këtë gjendje" / "bëj këtë hap" |
| Idempotent | ekzekutimi i dytë nuk ndryshon asgjë |
| Mock provider | provider i rremë për teste pa Azure |
| Health check | thirrje periodike që kontrollon nëse aplikacioni është gjallë |
| Cold start | vonesa kur aplikacioni niset pas pushimit |
| Checkov | skaner sigurie për kodin Terraform |
