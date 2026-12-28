# Every GCP product is an API that must be switched on per project before you can create anything in it.

locals {
  apis = [
    "run.googleapis.com",                  # Cloud Run (app + kill switch function)
    "pubsub.googleapis.com",               # Gmail push notifications, budget alerts
    "firestore.googleapis.com",            # history cursor
    "secretmanager.googleapis.com",        # Gmail token, Gemini key
    "cloudscheduler.googleapis.com",       # daily summary, watch renewal
    "artifactregistry.googleapis.com",     # container images
    "cloudbuild.googleapis.com",           # builds images (make push, function deploys)
    "cloudfunctions.googleapis.com",       # kill switch
    "eventarc.googleapis.com",             # wires the budget topic to the kill switch
    "storage.googleapis.com",              # kill switch source zip
    "gmail.googleapis.com",                # the app's OAuth client lives in this project
    "iam.googleapis.com",                  # service accounts
    "billingbudgets.googleapis.com",       # the $1 budget
    "cloudbilling.googleapis.com",         # kill switch unlinks billing through this
    "cloudresourcemanager.googleapis.com", # project-level IAM
  ]
}

resource "google_project_service" "apis" {
  for_each = toset(local.apis)
  service  = each.value

  # Don't switch the API off on `terraform destroy`: that can break things Terraform doesn't own.
  disable_on_destroy = false
}
