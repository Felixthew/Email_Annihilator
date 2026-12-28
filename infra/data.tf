# Stateful resources. These hold data, so a "-/+ replace" on any of them in a plan means data loss: stop and read.

# History cursor. Only the "(default)" database gets the Firestore free tier.
resource "google_firestore_database" "default" {
  name        = "(default)"
  location_id = var.region
  type        = "FIRESTORE_NATIVE"

  # Belt and braces: GCP refuses to delete it, and `terraform destroy` only forgets it (ABANDON).
  delete_protection_state = "DELETE_PROTECTION_ENABLED"
  deletion_policy         = "ABANDON"

  depends_on = [google_project_service.apis]
}

# Secret *containers* only. Values are uploaded outside Terraform (make update-token), because anything
# Terraform sets ends up in plain text in the state file.
# One replica in our region: free tier counts active versions per replica location.
resource "google_secret_manager_secret" "app" {
  for_each  = toset(["GMAIL_TOKEN", "GEMINI_API_KEY"])
  secret_id = each.value

  replication {
    user_managed {
      replicas {
        location = var.region
      }
    }
  }

  depends_on = [google_project_service.apis]
}

# Container images for the app and the kill switch. Cleanup keeps storage under the 0.5 GB free tier:
# the 2 newest versions of each image survive, everything else is deleted.
resource "google_artifact_registry_repository" "images" {
  repository_id = "email-summarizer"
  location      = var.region
  format        = "DOCKER"

  cleanup_policy_dry_run = false
  cleanup_policies {
    id     = "keep-latest-2"
    action = "KEEP"
    most_recent_versions {
      keep_count = 2
    }
  }
  cleanup_policies {
    id     = "delete-rest"
    action = "DELETE"
    condition {
      tag_state = "ANY"
    }
  }

  depends_on = [google_project_service.apis]
}
