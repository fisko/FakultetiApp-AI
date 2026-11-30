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

output "portali" {
  description = "Hape Foundry portal dhe zgjidh projektin tënd"
  value       = "https://ai.azure.com"
}
