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

variable "skadon" {
  description = "Data (YYYY-MM-DD) pas së cilës burimet mund të fshihen automatikisht. Bosh = pa datë."
  type        = string
  default     = ""
}
