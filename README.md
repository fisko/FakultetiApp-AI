# FakultetiApp-AI: Mësimi 4, Microsoft Foundry me Terraform

Vazhdim i mësimeve të mëparshme (Azure me CLI, pastaj Terraform). Këtu ndërtojmë me Terraform një
**Asistent të Fakultetit**: një faqe web që ia dërgon pyetjen një modeli AI në **Microsoft Foundry** dhe shfaq përgjigjen shqip,
**pa asnjë çelës API apo fjalëkalim**.

![Arkitektura](docs/img/arkitektura-foundry.svg)

## Objektivat

Në fund të mësimit do të dini:

1. Të shpjegoni çfarë janë LLM, token, TPM, Foundry resource, Project dhe deployment.
2. Të krijoni me Terraform një Foundry me model, Web App dhe role RBAC.
3. Të shpjegoni si një aplikacion thërret një model me **Managed Identity** dhe `DefaultAzureCredential`.
4. Ta ekzekutoni të njëjtin aplikacion në Azure dhe lokalisht pa ndryshuar kodin.
5. Të diagnostikoni gabimet më të shpeshta (401/403, 404, 429, kuota, modele të vjetruara).
6. Të krahasoni Azure CLI me Terraform për të njëjtën infrastrukturë.
7. Ta mbani koston nën kontroll dhe ta fshini gjithçka.

## Parakushtet

- Mësimi 3 (Terraform bazë: `init`, `plan`, `apply`, `destroy`, state).
- Azure CLI, Terraform ≥ 1.6, .NET 10 SDK, PowerShell.
- Owner në Resource Group-in tuaj (Terraform krijon role).

## Dokumentimi (lexojeni sipas radhës)

| # | Skedari | Përmbajtja | Koha |
|---|---|---|---|
| 1 | [01-sqarim.md](docs/01-sqarim.md) | AI në cloud, LLM, token, Foundry, kostoja, pse Terraform | 20 min |
| 2 | [02-arkitektura.md](docs/02-arkitektura.md) | Vizatimi, çdo pjesë, rrjedha e një pyetjeje, rolet | 20 min |
| 3 | [03-terraform.md](docs/03-terraform.md) | Kodi Terraform burim pas burimi, grafi, testet, CLI kundrejt Terraform | 30 min |
| 4 | [04-aplikacioni.md](docs/04-aplikacioni.md) | `Program.cs`: token, kërkesa, përgjigja, gabimet, ekzekutimi lokal | 20 min |
| 5 | [05-demo.md](docs/05-demo.md) | Demo e plotë: apply, prova, deploy, log-e, portali, pastrimi | 45 min |
| 6 | [06-ushtrime.md](docs/06-ushtrime.md) | 27 ushtrime në 7 nivele + sfida + çfarë dorëzoni | 2-4 orë |
| 7 | [07-kostot-siguria-fjalori.md](docs/07-kostot-siguria-fjalori.md) | Kostot, siguria, probleme të zakonshme, fjalori | referencë |

## Struktura e repo-s

```text
hapi-1-foundry/        Foundry + Project (në grupin ekzistues rg-<emri>)            (3 burime)
hapi-2-modeli/         + model GPT (deployment)                                     (4 burime)
hapi-3-webapp/         + App Service Plan, Web App me Managed Identity, 3 role     (9 burime)
  tests/               teste Terraform me mock (pa Azure)
app/                   Asistenti, .NET 10 minimal API
scripts/
  deploy-app.ps1       publikon aplikacionin (ZIP i saktë për Linux)
  krahasim-cli.ps1     e njëjta infrastrukturë me Azure CLI, për krahasim
docs/                  dokumentimi
.github/workflows/     fmt, validate, test, Checkov në çdo push
```

Çdo hap është i plotë më vete. Mund të ndërtoni gradualisht 1 → 2 → 3, ose të shkoni drejt te hapi 3.

**Ku punojmë?** Në subscription-in e fakultetit, në grupin tuaj ekzistues `rg-<emri>` (East US). Terraform e lexon grupin,
nuk e krijon; burimet AI shkojnë në `swedencentral`. `terraform destroy` fshin vetëm burimet AI, jo grupin.

## Fillim i shpejtë

```powershell
az login --tenant <TENANT_ID>
az account set --subscription <SUBSCRIPTION_ID>
cd hapi-3-webapp
Copy-Item terraform.tfvars.example terraform.tfvars   # plotësoni subscription_id dhe emri
terraform init
terraform test
terraform apply
terraform output -raw deploy_komanda                  # ekzekutojeni nga rrënja e repo-s
```

Hapni `terraform output -raw app_url`. Në fund: `terraform destroy`. Detajet te [docs/05-demo.md](docs/05-demo.md).

## E keni përfunduar kur

- [ ] `terraform test` kalon dhe `terraform plan` i dytë thotë *No changes*.
- [ ] `az rest` nga terminali kthen përgjigje nga modeli.
- [ ] Aplikacioni në Azure përgjigjet shqip dhe shfaq tokenat.
- [ ] E keni ekzekutuar aplikacionin edhe lokalisht.
- [ ] Mund të shpjegoni pse nuk ka asnjë çelës API në gjithë projektin.
- [ ] Keni bërë `terraform destroy`, `list-deleted` është bosh dhe grupi `rg-<emri>` ka mbetur.

> Nëse `apply` dështon me `715-123420 ... unusual activity`, mos e përsëritni: njoftoni profesorin.
> Shih [07, problemet](docs/07-kostot-siguria-fjalori.md#73-probleme-të-zakonshme).
