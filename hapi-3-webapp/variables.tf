# variables.tf — hyrjet e konfigurimit (si parametrat e një funksioni).

variable "subscription_id" {
  description = "ID e subscription-it (az account show --query id -o tsv)"
  type        = string
}

variable "emri" {
  description = "Emri juaj i vogël, pa hapësira (p.sh. ardian)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{2,10}$", var.emri))
    error_message = "Emri duhet të ketë 2-10 shkronja të vogla ose numra, pa hapësira."
  }
}

variable "location" {
  description = "Rajoni. swedencentral ka modelet e vogla GPT me kuotë të mirë."
  type        = string
  default     = "swedencentral"
}

variable "modeli_emri" {
  description = "Emri i modelit në katalogun e Foundry"
  type        = string
  default     = "gpt-5.4-nano" # modeli më i vogël dhe më i lirë i familjes GPT-5.4
}

variable "modeli_versioni" {
  description = "Versioni i modelit"
  type        = string
  default     = "2026-03-17"
}

variable "modeli_deployment" {
  description = "Emri i deployment-it (aplikacioni e përdor këtë emër)"
  type        = string
  default     = "asistenti"
}

variable "modeli_kapaciteti" {
  description = "Kapaciteti në mijëra tokena/minutë (TPM). 2 = 2.000 TPM. E ulët = kosto e kufizuar."
  type        = number
  default     = 2

  # Subscription-i është i përbashkët: mos e rrisni mbi 5 (5.000 TPM).
  validation {
    condition     = var.modeli_kapaciteti >= 1 && var.modeli_kapaciteti <= 5
    error_message = "Për mësim lejohen vetëm 1-5 (mijë TPM). Subscription-i është i përbashkët."
  }
}

variable "plan_sku" {
  description = "Niveli i App Service Plan. F1 = falas."
  type        = string
  default     = "F1"
}

variable "dotnet_version" {
  description = ".NET i Web App"
  type        = string
  default     = "10.0"
}

variable "skadon" {
  description = "Data (YYYY-MM-DD) pas së cilës burimet mund të fshihen automatikisht. Bosh = pa datë."
  type        = string
  default     = ""
}
