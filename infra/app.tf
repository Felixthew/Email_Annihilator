
resource "google_service_account" "app" {
  account_id   = "email-summarizer"
  display_name = "Cloud Run runtime for the summarizer"
  depends_on   = [google_project_service.apis]
}

# Read access to just our two secrets, not every secret in the project
resource "google_secret_manager_secret_iam_member" "app" {
  for_each  = google_secret_manager_secret.app
  secret_id = each.value.id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.app.email}"
}

# Firestore read/write for the history cursor
resource "google_project_iam_member" "app_firestore" {
  project = var.project_id
  role    = "roles/datastore.user"
  member  = "serviceAccount:${google_service_account.app.email}"
}

data "google_cloud_run_v2_service" "app" {
  name     = "email-summarizer"
  location = var.region
}

resource "google_cloud_scheduler_job" "daily_summary" {
  name      = "daily-summary"
  region    = var.region
  schedule  = "0 8 * * *"
  time_zone = "America/New_York"

  # Cloud Run's 5 min cap.
  attempt_deadline = "300s"

  http_target {
    http_method = "POST"
    uri         = "${data.google_cloud_run_v2_service.app.uri}/trigger/scheduled"
  }

  depends_on = [google_project_service.apis]
}