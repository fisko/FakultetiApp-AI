# 4. Demo hap pas hapi

Kjo është rruga e plotë që e kam provuar realisht në subscription-in e klasës.

## 4.0 Parakushtet

- Azure CLI (`az`), Terraform ≥ 1.6, .NET 10 SDK, PowerShell.
- Llogari me të drejta Contributor + User Access Administrator (ose Owner) në grupin tuaj, sepse Terraform krijon role.
- Subscription ku ofrohet Foundry (provider-i `Microsoft.CognitiveServices` i regjistruar):

```powershell
az login
az account set --subscription <ID_E_SUBSCRIPTION>
az account show --query "{tenant:tenantId, sub:id}" -o table     # KONTROLLONI se jeni në subscription-in e duhur
az provider register -n Microsoft.CognitiveServices --wait
```

## 4.1 Hapi 1: Foundry dhe Project

```powershell
cd hapi-1-foundry
Copy-Item terraform.tfvars.example terraform.tfvars   # ndryshoni subscription_id dhe emri
terraform init
terraform plan
terraform apply
```

Prisni rreth 1-2 minuta. Hapni https://ai.azure.com, zgjidhni projektin tuaj: do ta shihni bosh (ende pa model).

Për ta vazhduar me hapi-2 pa dyfishuar burime, së pari fshini këtë hap (`terraform destroy`) ose punoni drejt në hapi-3.

## 4.2 Hapi 2: modeli

Së pari shihni cilat modele janë të lejuara **tani** në rajonin tuaj:

```powershell
az cognitiveservices model list -l swedencentral `
  --query "[?model.format=='OpenAI' && starts_with(model.name,'gpt-5')].{model:model.name, versioni:model.version, gjendja:model.lifecycleStatus}" -o table
az cognitiveservices usage list -l swedencentral `
  --query "[?contains(name.value,'gpt-5.4-nano')].{kuota:name.value, perdorur:currentValue, limiti:limit}" -o table
```

Pastaj:

```powershell
cd ..\hapi-2-modeli
Copy-Item terraform.tfvars.example terraform.tfvars
terraform init; terraform apply
```

## 4.3 Hapi 3: Web App dhe rolet

```powershell
cd ..\hapi-3-webapp
Copy-Item terraform.tfvars.example terraform.tfvars
terraform init
terraform test          # testet pa Azure
terraform plan
terraform apply
```

Terraform tregon në fund: `app_url`, `app_emri`, `foundry_endpoint`, `resource_group`.

## 4.4 Provoni modelin nga terminali (pa aplikacion)

Kjo vërteton rolin tuaj dhe modelin:

```powershell
$ep = terraform output -raw foundry_endpoint
'{"messages":[{"role":"user","content":"Shpjego shkurt shqip: cfare eshte Terraform?"}],"max_completion_tokens":500,"reasoning_effort":"minimal"}' |
  Set-Content $env:TEMP\b.json -Encoding ASCII
az rest --method post `
  --url "${ep}openai/deployments/asistenti/chat/completions?api-version=2024-10-21" `
  --resource https://cognitiveservices.azure.com `
  --body "@$env:TEMP\b.json" --query "choices[0].message.content" -o tsv
```

Nëse merrni 401/403, roli ende po përhapet (prisni 1-2 minuta) ose po përdorni tenant tjetër.

## 4.5 Publikoni aplikacionin

```powershell
cd ..
.\scripts\deploy-app.ps1 -ResourceGroup (terraform -chdir=hapi-3-webapp output -raw resource_group) `
                        -AppName       (terraform -chdir=hapi-3-webapp output -raw app_emri)
```

Hapni `app_url` në shfletues. Kontrolli i shpejtë: `https://<app>.azurewebsites.net/health` kthen endpoint-in dhe emrin e deployment-it.
Pyetja e parë mund të vonojë (F1 "ftohet" dhe niset për herë të parë).

## 4.6 Shikoni në Portal

- Resource Group: Foundry (lloji "Foundry"), Web App, App Service Plan.
- Foundry resource → **Access control (IAM)** → Role assignments: shihni identitetin e Web App me rolin OpenAI User.
- https://ai.azure.com → projekti → **Models + endpoints** → `asistenti` → **Playground**: provoni të njëjtin model me kod zero.

## 4.7 Pastrimi

```powershell
cd hapi-3-webapp
terraform destroy
```

Fshin gjithçka që krijoi Terraform (grupin, Foundry, modelin, Web App, rolet). Foundry fshihet "soft", por provider-i azurerm e spastron automatikisht (e verifikuam: `az cognitiveservices account list-deleted` del bosh).
Nëse ndonjëherë mbetet i fshirë "soft" dhe merrni gabim emri, spastrojeni: `az cognitiveservices account purge -n <emri> -g <grupi> -l <rajoni>`.

Vazhdoni te [05-ushtrime.md](05-ushtrime.md).
