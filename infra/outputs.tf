output "image_repo" {
  description = "Where make push sends images"
  value       = "${var.region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.images.repository_id}"
}

output "gmail_topic" {
  description = "Goes in config.Settings.topic"
  value       = google_pubsub_topic.gmail_push.id
}
