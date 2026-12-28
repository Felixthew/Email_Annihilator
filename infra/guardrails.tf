# Cost guardrails. GCP has no spending cap, so: budget -> Pub/Sub -> function that unlinks billing.
# Billing data lags by hours, so this is a backstop, not an exact $0 ceiling.

resource "google_pubsub_topic" "billing_alerts" {
  name       = "billing-alerts"
  depends_on = [google_project_service.apis]
}

resource "google_billing_budget" "monthly" {
  billing_account = var.billing_account
  display_name    = "${var.project_id} monthly"

  budget_filter {
    projects = ["projects/${data.google_project.this.number}"]
  }

  # Currency left unset: defaults to the billing account's currency.
  amount {
    specified_amount {
      units = tostring(var.budget_usd)
    }
  }

  # Emails go to the billing account admins (you). 1% of $1 = the first cent.
  threshold_rules { threshold_percent = 0.01 }
  threshold_rules { threshold_percent = 0.5 }
  threshold_rules { threshold_percent = 1.0 }
  threshold_rules {
    threshold_percent = 1.0
    spend_basis       = "FORECASTED_SPEND"
  }

  # Also publish every budget update (several a day) to the topic the kill switch listens on.
  all_updates_rule {
    pubsub_topic = google_pubsub_topic.billing_alerts.id
  }

  depends_on = [google_project_service.apis]
}

# --- Kill switch function ---

# Runs the function. Only power: unlink billing from THIS project.
resource "google_service_account" "killswitch" {
  account_id   = "killswitch"
  display_name = "Kill switch: unlinks billing when over budget"
  depends_on   = [google_project_service.apis]
}

resource "google_project_iam_member" "killswitch_billing" {
  project = var.project_id
  role    = "roles/billing.projectManager"
  member  = "serviceAccount:${google_service_account.killswitch.email}"
}

# Builds the function's container. Explicit, instead of relying on whatever default build account the project has.
resource "google_service_account" "builder" {
  account_id   = "builder"
  display_name = "Cloud Build for function deploys"
  depends_on   = [google_project_service.apis]
}

resource "google_project_iam_member" "builder" {
  project = var.project_id
  role    = "roles/cloudbuild.builds.builder"
  member  = "serviceAccount:${google_service_account.builder.email}"
}

# Function source: zip ../killswitch and upload it. The md5 in the object name means a code change
# produces a new object, which makes Terraform redeploy the function.
data "archive_file" "killswitch" {
  type        = "zip"
  source_dir  = "${path.module}/../killswitch"
  output_path = "${path.module}/.build/killswitch.zip"
}

# us-east1: Cloud Storage's free tier only covers a few US regions.
resource "google_storage_bucket" "fn_source" {
  name                        = "${var.project_id}-fn-source"
  location                    = "US-EAST1"
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced" # can never be made public, even by mistake
  force_destroy               = true
  depends_on                  = [google_project_service.apis]
}

resource "google_storage_bucket_object" "killswitch" {
  name   = "killswitch-${data.archive_file.killswitch.output_md5}.zip"
  bucket = google_storage_bucket.fn_source.name
  source = data.archive_file.killswitch.output_path
}

resource "google_cloudfunctions2_function" "killswitch" {
  name     = "killswitch"
  location = var.region

  build_config {
    runtime         = "python312"
    entry_point     = "stop_billing"
    service_account = google_service_account.builder.id
    # Reuse our repo so the cleanup policy covers the function's images too.
    docker_repository = google_artifact_registry_repository.images.id
    source {
      storage_source {
        bucket = google_storage_bucket.fn_source.name
        object = google_storage_bucket_object.killswitch.name
      }
    }
  }

  service_config {
    max_instance_count    = 1
    available_memory      = "256M"
    service_account_email = google_service_account.killswitch.email
    environment_variables = {
      PROJECT_ID = var.project_id
    }
  }

  event_trigger {
    trigger_region        = var.region
    event_type            = "google.cloud.pubsub.topic.v1.messagePublished"
    pubsub_topic          = google_pubsub_topic.billing_alerts.id
    retry_policy          = "RETRY_POLICY_DO_NOT_RETRY"
    service_account_email = google_service_account.killswitch.email
  }

  depends_on = [google_project_iam_member.builder]
}

# The trigger delivers events by calling the function's underlying Cloud Run service, so its account needs invoke rights.
resource "google_cloud_run_service_iam_member" "killswitch_invoker" {
  location = var.region
  service  = google_cloudfunctions2_function.killswitch.name
  role     = "roles/run.invoker"
  member   = "serviceAccount:${google_service_account.killswitch.email}"
}
