# krahasim-cli.ps1 — E NJËJTA infrastrukturë si hapi-3-webapp, por me komanda Azure CLI.
# Qëllimi: ta krahasoni me Terraform (shih docs/03-terraform.md, seksioni "CLI kundrejt Terraform").
#
# Përdorimi:   .\scripts\krahasim-cli.ps1 -Emri ardiancli
# Pastrimi:    az group delete -n rg-ai-ardiancli --yes
#              az cognitiveservices account purge -n <ai-emri> -g rg-ai-ardiancli -l swedencentral
#
# Vini re: këtu NUK ka "state". Nëse e ekzekutoni dy herë, skripti krijon një prapashtesë të re
# dhe burime të reja. Nuk di të fshijë apo të ndryshojë; këtë Terraform e bën vetë.
param(
    [Parameter(Mandatory)] [ValidatePattern("^[a-z0-9]{2,12}$")] [string] $Emri,
    [string] $Location = "swedencentral",
    [string] $Modeli = "gpt-5.4-nano",
    [string] $Versioni = "2026-03-17"
)

$ErrorActionPreference = "Continue" # az shkruan paralajmërime te stderr; gabimet i kapim me $LASTEXITCODE
function Kontrollo($hapi) { if ($LASTEXITCODE -ne 0) { throw "Dështoi: $hapi" } }

# Prapashtesë e rastësishme (në Terraform: random_string)
$sfx = -join ((97..122) + (48..57) | Get-Random -Count 5 | ForEach-Object { [char]$_ })
$rg = "rg-ai-$Emri"
$ai = "ai-$Emri-$sfx"
$plan = "plan-ai-$Emri"
$app = "app-ai-$Emri-$sfx"

Write-Host "1/8 Resource Group $rg" -ForegroundColor Cyan
az group create -n $rg -l $Location --tags projekti=FakultetiApp-AI studenti=$Emri krijuar=cli -o none
Kontrollo "group create"

Write-Host "2/8 Foundry resource $ai" -ForegroundColor Cyan
az cognitiveservices account create -n $ai -g $rg -l $Location --kind AIServices --sku S0 `
    --custom-domain $ai --allow-project-management --assign-identity --yes -o none
Kontrollo "account create"
$aiId = az cognitiveservices account show -n $ai -g $rg --query id -o tsv
$endpoint = az cognitiveservices account show -n $ai -g $rg --query properties.endpoint -o tsv

Write-Host "3/8 Çaktivizo çelësat (local auth)" -ForegroundColor Cyan
# CLI nuk ka parametër për këtë: e ndryshojmë vetinë direkt (në Terraform: local_auth_enabled = false)
az resource update --ids $aiId --set properties.disableLocalAuth=true -o none
Kontrollo "disableLocalAuth"

Write-Host "4/8 Project" -ForegroundColor Cyan
az cognitiveservices account project create -n $ai -g $rg -l $Location --project-name "projekti-$Emri" `
    --display-name "Projekti i $Emri" --assign-identity -o none
Kontrollo "project create"

Write-Host "5/8 Modeli $Modeli -> deployment 'asistenti'" -ForegroundColor Cyan
az cognitiveservices account deployment create -n $ai -g $rg --deployment-name asistenti `
    --model-format OpenAI --model-name $Modeli --model-version $Versioni `
    --sku-name GlobalStandard --sku-capacity 10 -o none
Kontrollo "deployment create"

Write-Host "6/8 App Service Plan F1 + Web App me Managed Identity" -ForegroundColor Cyan
az appservice plan create -n $plan -g $rg -l $Location --is-linux --sku F1 -o none
Kontrollo "plan create"
az webapp create -n $app -g $rg -p $plan --runtime "DOTNETCORE:10.0" -o none
Kontrollo "webapp create"
az webapp update -n $app -g $rg --https-only true -o none
az webapp config set -n $app -g $rg --ftps-state Disabled --http20-enabled true -o none
# Managed Identity (në Terraform: identity { type = "SystemAssigned" }); kthen principalId
$appPid = az webapp identity assign -n $app -g $rg --query principalId -o tsv
Kontrollo "identity assign"

Write-Host "7/8 App settings (pa sekret)" -ForegroundColor Cyan
az webapp config appsettings set -n $app -g $rg --settings FOUNDRY_ENDPOINT=$endpoint MODEL_DEPLOYMENT=asistenti -o none
Kontrollo "appsettings"

Write-Host "8/8 Rolet (Web App + ju)" -ForegroundColor Cyan
$une = az ad signed-in-user show --query id -o tsv
az role assignment create --assignee-object-id $appPid --assignee-principal-type ServicePrincipal `
    --role "Cognitive Services OpenAI User" --scope $aiId -o none
Kontrollo "rol app"
az role assignment create --assignee-object-id $une --assignee-principal-type User `
    --role "Cognitive Services OpenAI User" --scope $aiId -o none
az role assignment create --assignee-object-id $une --assignee-principal-type User `
    --role "Foundry User" --scope $aiId -o none

Write-Host ""
Write-Host "Gati. Foundry: $ai   Web App: https://$app.azurewebsites.net" -ForegroundColor Green
Write-Host "Publikimi:  .\scripts\deploy-app.ps1 -ResourceGroup $rg -AppName $app"
Write-Host "Pastrimi:   az group delete -n $rg --yes; az cognitiveservices account purge -n $ai -g $rg -l $Location"
