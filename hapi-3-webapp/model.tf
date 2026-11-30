# model.tf — hapi 2: vendosim (deploy) një model GPT brenda Foundry.
# "Deployment" = një kopje e emëruar e modelit me kapacitet të caktuar; aplikacioni e thërret me emrin e deployment-it.

resource "azurerm_cognitive_deployment" "modeli" {
  name                 = var.modeli_deployment # emri që përdor aplikacioni (jo domosdoshmërisht emri i modelit)
  cognitive_account_id = azurerm_cognitive_account.foundry.id

  model {
    format  = "OpenAI"
    name    = var.modeli_emri     # p.sh. gpt-4o-mini
    version = var.modeli_versioni # versioni i modelit
  }

  sku {
    name = "GlobalStandard" # trafiku rrugëzohet globalisht; kuota më e madhe, çmimi sipas përdorimit
    # capacity = mijëra tokena në minutë (TPM). 10 = 10.000 TPM: mjafton për mësim dhe e kufizon koston.
    capacity = var.modeli_kapaciteti
  }
}
