# Which plugins Terraform needs, and how they talk to GCP.
# State is local (infra/terraform.tfstate, gitignored). Don't lose it: it's how Terraform knows what it owns.

terraform {
  required_version = ">= 1.5"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 6.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = ">= 2.4"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region

  # Auth comes from `gcloud auth application-default login` (ADC), not the gcloud CLI login.
  # Some APIs (billing budgets) need an explicit project to bill the API call to when using user credentials.
  user_project_override = true
  billing_project       = var.project_id
}

# Looked up, not created: we need the project *number* for budgets and service agent emails.
data "google_project" "this" {}
