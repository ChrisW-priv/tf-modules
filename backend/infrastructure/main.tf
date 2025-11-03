# -------------------------------------------------------------------------------------
# API ENABLEMENT
# Enables necessary Google Cloud APIs for the application.
# -------------------------------------------------------------------------------------

resource "google_project_service" "service" {
  for_each = toset([
    "cloudresourcemanager.googleapis.com",
    "serviceusage.googleapis.com",
  ])
  project            = var.google_project_id
  service            = each.value
  disable_on_destroy = true
}

module "profile_pic_bucket" {
  source            = "./modules/storage-bucket"
  name              = "girl-test-profile-pic-bucket"
  google_project_id = var.google_project_id
  location          = var.google_region
  permissions = [
    {
      member = "allUsers"
      role   = "roles/storage.objectViewer"
    }
  ]
}

module "monolith" {
  source            = "./modules/django-monolith"
  google_project_id = var.google_project_id
  location          = var.google_region
  application_name  = "django-monolith"
}

resource "google_service_account" "sa" {
  account_id   = "function-sa"
  display_name = "Test Cloud Function Service Account"
}

module "cloudrun_function" {
  source                = "./modules/cloudrun-function"
  google_project_id     = var.google_project_id
  location              = var.google_region
  name                  = "test_function"
  function_directory    = "src/func1"
  service_account_email = google_service_account.sa.email
  description           = "Test function"
  environment_variables = {
    "TEST_VARIABLE"    = "test_value",
    "ANOTHER_VARIABLE" = "another_value"
  }
}
