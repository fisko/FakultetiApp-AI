# 6. Kostot, siguria, probleme të zakonshme, fjalori

## 6.1 Kostot

| Burimi | Kosto |
|---|---|
| Foundry resource (S0) dhe Project | pa kosto fikse |
| Model deployment (GlobalStandard) | vetëm sipas tokenave të përdorur |
| Web App F1 | falas |
| Role, identitete | falas |

Mbrojtjet në projekt: kapaciteti i ulët (10K TPM), `max_completion_tokens`, kufiri 500 shkronja për pyetje, dhe `terraform destroy`
në fund. Shikoni koston reale te **Cost Management**; mos supozoni vlera nga ky dokument, sepse çmimet ndryshojnë.

## 6.2 Siguria

- **Pa çelësa**: `local_auth_enabled = false`; hyrje vetëm me Entra ID.
- **Least privilege**: aplikacioni ka vetëm `Cognitive Services OpenAI User`.
- **HTTPS vetëm**, FTPS i çaktivizuar, HTTP/2 aktiv.
- **Asnjë sekret në kod**: te `app_settings` vetëm adresa dhe emri i deployment-it.
- Aplikacioni është **publik** dhe pa login: kushdo që e di adresën mund ta përdorë dhe ta shpenzojë kuotën tuaj. Për demo është në rregull;
  për prodhim shtoni autentikim (App Service Authentication) dhe kufizim shpejtësie. Checkov e shënon këtë.
- Checkov raporton gjetje për Web App dhe për çelësat e menaxhuar nga klienti. Në mësim i shohim por nuk i ndalojmë (`soft_fail`).

## 6.3 Probleme të zakonshme

| Mesazhi | Shkaku dhe zgjidhja |
|---|---|
| `ServiceModelDeprecating` | modeli po del nga përdorimi; zgjidhni një model tjetër (komanda te 04-demo, hapi 2) |
| `could not find role "Azure AI User"` | roli u riemërua në `Foundry User` |
| `InsufficientQuota` / kuota 0 | provoni rajon tjetër (`location`) ose model tjetër; kontrolloni `az cognitiveservices usage list` |
| 401 / 403 nga modeli | roli ende nuk është përhapur (1-2 min), ose jeni në tenant/subscription tjetër |
| `CustomSubDomainNameNotUnique` | emri është marrë; ndryshoni `emri` ose rigjeneroni prapashtesën |
| `FlagMustBeSetForRestore` / emër i zënë pas destroy | Foundry fshihet "soft"; bëni `az cognitiveservices account purge` |
| Deploy i app dështon me `rsync ... runtimes\win\...` | ZIP me rrugë `\`; përdorni `scripts/deploy-app.ps1` |
| Faqja ngadalë herën e parë | F1 niset "nga e ftohta"; prisni ose rifreskoni |
| `Error: Unsupported argument` | versioni i provider-it; kontrolloni `terraform init -upgrade` |
| `reasoning_effort`/`max_tokens` refuzohet | modelet GPT-5 përdorin `max_completion_tokens` (jo `max_tokens`) dhe nuk pranojnë `temperature` |

## 6.4 Fjalori

| Fjala | Kuptimi |
|---|---|
| Foundry | platforma e Azure për aplikacione AI |
| AIServices | lloji i resource-it që përfaqëson Foundry |
| Project | hapësira e punës brenda Foundry |
| Deployment | modeli i vendosur me emër dhe kapacitet |
| LLM | model i madh gjuhësor |
| Token | njësia e tekstit që faturohet |
| TPM | tokena në minutë (kuota) |
| Prompt i sistemit | udhëzimi fillestar i modelit |
| Endpoint | adresa e shërbimit |
| Entra ID | shërbimi i identitetit të Azure (ish Azure AD) |
| Managed Identity | identitet automatik i një burimi, pa fjalëkalim |
| RBAC | kontroll aksesi me role |
| Role assignment | dhënia e një roli një identiteti në një scope |
| Scope | niveli ku vlen roli (burim, grup, subscription) |
| Least privilege | jepet vetëm aksesi i nevojshëm |
| RAG | përgjigje nga dokumentet tuaja (kërkim + model) |
| Mock provider | provider i rremë për teste pa Azure |
