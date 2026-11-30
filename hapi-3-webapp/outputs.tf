# outputs.tf — vlerat që Terraform i shfaq pas "apply".

output "resource_group" {
  value = data.azurerm_resource_group.rg.name
}

output "foundry_emri" {
  value = azurerm_cognitive_account.foundry.name
}

output "foundry_endpoint" {
  description = "Adresa e shërbimit (pa çelës; hyhet me Entra ID)"
  value       = azurerm_cognitive_account.foundry.endpoint
}

output "projekti" {
  value = azurerm_cognitive_account_project.projekti.name
}

output "modeli_deployment" {
  value = azurerm_cognitive_deployment.modeli.name
}

output "app_url" {
  value = "https://${azurerm_linux_web_app.app.default_hostname}"
}

output "app_emri" {
  value = azurerm_linux_web_app.app.name
}

output "deploy_komanda" {
  description = "Komanda e gatshme për të publikuar aplikacionin (ekzekutojeni nga rrënja e repo-s)"
  value       = ".\\scripts\\deploy-app.ps1 -ResourceGroup ${data.azurerm_resource_group.rg.name} -AppName ${azurerm_linux_web_app.app.name}"
}

output "portali" {
  description = "Hape Foundry portal dhe zgjidh projektin tënd"
  value       = "https://ai.azure.com"
}
