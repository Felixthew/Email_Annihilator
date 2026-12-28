# Inputs. Values live in terraform.tfvars (gitignored, holds the billing account id).

variable "project_id" {
  type        = string
  description = "GCP project the app runs in"
}

variable "region" {
  type        = string
  description = "Region for regional resources (Cloud Run, Firestore, Artifact Registry, ...)"
  default     = "us-east4"
}

variable "billing_account" {
  type        = string
  description = "Billing account id (XXXXXX-XXXXXX-XXXXXX), used for the budget"
}

variable "budget_usd" {
  type        = number
  description = "Monthly budget. Spend above this triggers the kill switch, which unlinks billing."
  default     = 1
}
