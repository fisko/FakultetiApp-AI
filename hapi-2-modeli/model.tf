# model.tf — hapi 2: vendosim (deploy) një model GPT brenda Foundry.
# "Deployment" = një kopje e emëruar e modelit me kapacitet të caktuar; aplikacioni e thërret me emrin e deployment-it.

resource "azurerm_cognitive_deployment" "modeli" {
  name                 = var.modeli_deployment # emri që përdor aplikacioni (jo domosdoshmërisht emri i modelit)
  cognitive_account_id = azurerm_cognitive_account.foundry.id

  # Azure nuk lejon dy operacione njekohesisht te i njejti Foundry (409 RequestConflict):
  # prandaj modeli krijohet PASI te mbaroje Project-i.
  depends_on = [azurerm_cognitive_account_project.projekti]

  model {
    format  = "OpenAI"
    name    = var.modeli_emri     # p.sh. gpt-4o-mini
    version = var.modeli_versioni # versioni i modelit
  }

  sku {
    # VETËM GlobalStandard: paguhet sipas tokenave, pa kosto fikse. MOS përdorni Provisioned (shumë i shtrenjtë).
    name = "GlobalStandard"
    # capacity = mijëra tokena në minutë (TPM). 2 = 2.000 TPM: mjafton për provë dhe e kufizon koston.
    capacity = var.modeli_kapaciteti
  }
}
