resource "google_pubsub_topic" "gmail_push" {
  name       = "gmail-push"
  depends_on = [google_project_service.apis]
}

resource "google_pubsub_topic_iam_member" "gmail_can_publish" {
  member = "serviceAccount:gmail-api-push@system.gserviceaccount.com"
  role   = "roles/pubsub.publisher"
  topic  = google_pubsub_topic.gmail_push.id
}
