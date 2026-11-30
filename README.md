# FakultetiApp-AI — Mësimi 4: Microsoft Foundry me Terraform

Ky është vazhdimi i mësimeve të mëparshme (Azure me CLI, pastaj Terraform). Këtu ndërtojmë me Terraform
një **Asistent të Fakultetit**: një faqe web që i dërgon pyetjen një model AI në **Microsoft Foundry** dhe shfaq përgjigjen shqip.

![Arkitektura](docs/img/arkitektura-foundry.svg)

## Çfarë mësoni

- Çfarë është Foundry, modeli, tokeni dhe kuota.
- Si krijohen me Terraform: Foundry resource, Project, model deployment, Web App dhe rolet.
- Si e thërret aplikacioni modelin **pa asnjë fjalëkalim apo çelës** (Managed Identity + RBAC).
- Si e mbani koston nën kontroll dhe si e fshini gjithçka.

## Dokumentimi (lexojeni sipas radhës)

| Skedari | Përmbajtja |
|---|---|
| [01-sqarim.md](docs/01-sqarim.md) | Çfarë është AI në cloud, Foundry, modeli, tokeni, kostoja |
| [02-arkitektura.md](docs/02-arkitektura.md) | Vizatimi dhe shpjegimi i çdo kutie |
| [03-terraform.md](docs/03-terraform.md) | Kodi Terraform hap pas hapi (hapi-1, 2, 3) |
| [04-demo.md](docs/04-demo.md) | Demo e plotë: komandat, deploy i aplikacionit, prova |
| [05-ushtrime.md](docs/05-ushtrime.md) | Ushtrime për ju |
| [06-kostot-siguria-fjalori.md](docs/06-kostot-siguria-fjalori.md) | Kostot, siguria, probleme të zakonshme, fjalori |
| [per-profesorin.md](docs/per-profesorin.md) | Shënime për profesorin: çfarë u provua, çfarë jo |

## Struktura e repo-s

```
hapi-1-foundry/   Resource Group + Foundry + Project
hapi-2-modeli/    + model GPT (deployment)
hapi-3-webapp/    + Web App me Managed Identity + role (versioni i plotë, me teste)
app/              aplikacioni .NET 10 (Asistenti)
docs/             dokumentimi
.github/workflows/terraform.yml   format, validim, teste, Checkov
```

Çdo hapi është i plotë më vete: mund ta nisni nga hapi-1 dhe të kaloni te hapi-3, ose ta zbatoni drejt hapi-3.

## Fillim i shpejtë

```powershell
az login
az account set --subscription <ID_E_SUBSCRIPTION>
cd hapi-3-webapp
Copy-Item terraform.tfvars.example terraform.tfvars   # plotësoni subscription_id dhe emri
terraform init
terraform plan
terraform apply
```

Detajet te [docs/04-demo.md](docs/04-demo.md). Në fund fshini gjithçka: `terraform destroy`.
