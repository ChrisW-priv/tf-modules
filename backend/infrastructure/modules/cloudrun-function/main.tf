resource "google_project_service" "service" {
  for_each = toset([
    "cloudfunctions.googleapis.com",
    "cloudbuild.googleapis.com",
  ])
  project            = var.google_project_id
  service            = each.value
  disable_on_destroy = true
}

locals {
  project_root = abspath("${path.root}/..")
}


# Create zip from local directory
data "archive_file" "function_source" {
  type        = "zip"
  output_path = "${local.project_root}/${var.name}.zip"
  source_dir  = "${local.project_root}/${var.function_directory}"
}

# Temporary bucket for function deployment
resource "google_storage_bucket" "temp_function_bucket" {
  name                        = "${var.google_project_id}-function-deployment"
  location                    = var.location
  uniform_bucket_level_access = true
}

resource "google_storage_bucket_object" "function_zip" {
  name   = "function-${filemd5(data.archive_file.function_source.output_path)}.zip"
  bucket = google_storage_bucket.temp_function_bucket.name
  source = data.archive_file.function_source.output_path
}

resource "google_cloudfunctions2_function" "function" {
  name        = var.name
  location    = var.location
  description = var.description
  depends_on = [
    google_project_service.service,
    google_storage_bucket_object.function_zip,
  ]

  build_config {
    runtime     = var.runtime
    entry_point = var.entry_point

    source {
      storage_source {
        bucket = google_storage_bucket.temp_function_bucket.name
        object = google_storage_bucket_object.function_zip.name
      }
    }
  }

  service_config {
    max_instance_count = 100
    min_instance_count = 0
    available_memory   = var.available_memory
    timeout_seconds    = 60

    environment_variables = var.environment_variables

    # Use dedicated Cloud Function service account
    service_account_email = var.service_account_email
  }

  dynamic "event_trigger" {
    for_each = var.event_trigger != null ? [var.event_trigger] : []
    content {
      trigger_region = try(event_trigger.value.trigger_region, null)
      event_type     = event_trigger.value.event_type
      retry_policy   = try(event_trigger.value.retry_policy, null)

      dynamic "event_filters" {
        for_each = try(event_trigger.value.event_filters, [])
        content {
          attribute = event_filters.value.attribute
          value     = event_filters.value.value
          operator  = try(event_filters.value.operator, null)
        }
      }
    }
  }
}
