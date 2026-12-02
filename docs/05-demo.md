# 5. Demo hap pas hapi

> **Qëllimi i kapitullit:** ta ndërtoni gjithë sistemin vetë, ta provoni nga terminali dhe nga shfletuesi, ta shihni në
> portal, dhe ta fshini. Kjo rrugë është provuar realisht në subscription-in e klasës.
>
> **Koha:** rreth 45 minuta (shumica është pritje për Azure).

## 5.0 Parakushtet

| Mjeti | Kontrolli | Shënim |
|---|---|---|
| Azure CLI | `az version` | |
| Terraform ≥ 1.6 | `terraform version` | |
| .NET 10 SDK | `dotnet --version` | vetëm për hapin 5 dhe ekzekutimin lokal |
| PowerShell | | Windows PowerShell 5.1 ose PowerShell 7 |
| Leje | Contributor + User Access Administrator në `rg-<emri>` (i keni nga profesori) | Terraform krijon role |

```powershell
az login --tenant e7dd866d-a284-43a6-90aa-9aad6684a2f0
az account set --subscription 9f0f210c-952d-4f87-a34a-0f7c1f6a3dcb
az account show --query "{tenant:tenantId, sub:id, une:user.name}" -o table   # KONTROLLONI!
az group show -n rg-<emri> --query "{grupi:name, rajoni:location}" -o table   # grupi juaj ekziston?
```

> Punojmë në **subscription-in e fakultetit**, në grupin tuaj ekzistues `rg-<emri>`. Nuk krijoni grup të ri.
> Provider-i `Microsoft.CognitiveServices` është regjistruar tashmë nga profesori.

> `az` ndonjëherë kalon në një tenant tjetër (p.sh. ai i universitetit). Nëse gabimet flasin për "subscription not found",
> përsëritni `az account set`.

## 5.1 Hapi 1: Foundry dhe Project

```powershell
cd hapi-1-foundry
Copy-Item terraform.tfvars.example terraform.tfvars   # ndryshoni subscription_id dhe emri
terraform init
terraform plan        # LEXOJENI: 3 to add (grupi lexohet, nuk krijohet)
terraform apply
```

Rreth 1-2 minuta. Hapni https://ai.azure.com, zgjidhni projektin tuaj: është bosh, ende pa model.

**Shihni në portal:** Resource Group → burimi i llojit *Foundry* → **Overview** → endpoint-i; **Keys and Endpoint** → çelësat
janë të çaktivizuar.

Për të vazhduar pa dyfishuar burime, fshini këtë hap (`terraform destroy`) para hapit tjetër, ose shkoni drejt në hapi-3.

## 5.2 Hapi 2: modeli

Së pari shihni cilat modele lejohen **tani** dhe sa kuotë keni:

```powershell
az cognitiveservices model list -l swedencentral `
  --query "[?model.format=='OpenAI' && starts_with(model.name,'gpt-5')].{model:model.name, versioni:model.version, gjendja:model.lifecycleStatus}" -o table
az cognitiveservices usage list -l swedencentral `
  --query "[?contains(name.value,'gpt-5.4-nano')].{kuota:name.value, perdorur:currentValue, limiti:limit}" -o table
```

```powershell
cd ..\hapi-2-modeli
Copy-Item terraform.tfvars.example terraform.tfvars
terraform init
terraform apply       # 4 to add (modeli: GlobalStandard, 2K TPM; mos e rrisni)
```

**Shihni në portal:** https://ai.azure.com → projekti → **Models + endpoints** → `asistenti` → **Open in playground**.
Bëni një pyetje shqip: ky është i njëjti model që do të thërrasë aplikacioni.

## 5.3 Hapi 3: Web App dhe rolet

```powershell
cd ..\hapi-3-webapp
Copy-Item terraform.tfvars.example terraform.tfvars
terraform init
terraform test        # 3 passed, pa Azure
terraform plan        # 9 to add
terraform apply
```

Në fund Terraform shfaq output-et: `app_url`, `foundry_endpoint`, `deploy_komanda`, ...

## 5.4 Provoni modelin nga terminali (pa aplikacion)

Kjo vërteton se **ju** keni rol dhe modeli përgjigjet:

```powershell
$ep = terraform output -raw foundry_endpoint
'{"messages":[{"role":"user","content":"Shpjego shkurt shqip: cfare eshte Terraform?"}],"max_completion_tokens":500,"reasoning_effort":"minimal"}' |
  Set-Content $env:TEMP\b.json -Encoding ASCII
az rest --method post `
  --url "${ep}openai/deployments/asistenti/chat/completions?api-version=2024-10-21" `
  --resource https://cognitiveservices.azure.com `
  --body "@$env:TEMP\b.json" --query "choices[0].message.content" -o tsv
```

`--resource` i thotë `az` të marrë token për Foundry, njësoj si `DefaultAzureCredential` në aplikacion.
Nëse merrni 401/403, roli ende po përhapet (1-2 minuta) ose jeni në tenant tjetër.

## 5.5 Publikoni aplikacionin

Terraform ju jep komandën të gatshme:

```powershell
terraform output -raw deploy_komanda
cd ..
.\scripts\deploy-app.ps1 -ResourceGroup rg-<emri> -AppName app-ai-<emri>-<prapashtesa>   # ngjitni komandën
```

`deploy-app.ps1` bën `dotnet publish`, krijon ZIP-in (me rrugë `/` që i kupton Linux) dhe e dërgon me `az webapp deploy`.

**Kontrolli:**

```powershell
$url = terraform -chdir=hapi-3-webapp output -raw app_url
Invoke-RestMethod "$url/health"           # statusi: mirë
```

Hapni `app_url` në shfletues dhe bëni një pyetje. Poshtë përgjigjes shihni **modelin, tokenat dhe kohën**, p.sh.
`tokena: 72 hyrje + 51 dalje = 123 · 3408 ms`. Pyetja e parë mund të vonojë: F1 "fle" dhe zgjohet.

## 5.6 Log-et live

Në një terminal të dytë:

```powershell
az webapp log tail -g rg-<emri> -n app-ai-<emri>-<prapashtesa>
```

Bëni pyetje në faqe dhe shihni rreshta si `Pyetje e përgjigjur: 123 tokena në 3408 ms`. Kur ka gabim, këtu shihni
përgjigjen e plotë të Foundry. Kjo është mënyra e parë për të diagnostikuar.

## 5.7 Shikoni në Portal

| Ku | Çfarë shihni |
|---|---|
| Resource Group | Foundry, Web App, App Service Plan |
| Foundry → **Access control (IAM)** → Role assignments | identiteti i Web App me `Cognitive Services OpenAI User`; ju me dy role |
| Web App → **Identity** | System assigned: **On**, me Object ID |
| Web App → **Environment variables** | `FOUNDRY_ENDPOINT`, `MODEL_DEPLOYMENT`; asnjë çelës |
| Web App → **Health check** | `/health` |
| Foundry → **Monitoring → Metrics** | `Processed Inference Tokens`, `Requests` |
| https://ai.azure.com → projekti | modeli, playground, Content filters |

## 5.8 Pastrimi

```powershell
cd hapi-3-webapp
terraform destroy
az cognitiveservices account list-deleted -o table      # duhet të dalë bosh
```

Fshin gjithçka që krijoi Terraform. Foundry fshihet "soft", por provider-i azurerm e spastron automatikisht (e verifikuam).
Nëse mbetet aty, spastrojeni: `az cognitiveservices account purge -n <emri> -g <grupi> -l swedencentral`.

## 5.9 Nëse dështon modeli me `715-123420`

```text
Our system has detected this request as unusual activity for your account
```

Ky **nuk** është gabim në kodin tuaj. Është mbrojtja e Azure kundër mashtrimit, që ndonjëherë bllokon deployment-e
të reja GPT kur shumë krijohen njëkohësisht në të njëjtin subscription (p.sh. gjithë klasa në të njëjtën minutë).
**Mos e përsëritni shumë herë**, sepse e përkeqëson. Njoftoni profesorin; ai hap një kërkesë te Azure Support.
Ndërkohë mund të punoni me hapi-1 dhe me playground-in e një kolegu.

Vazhdoni te [06-ushtrime.md](06-ushtrime.md).
