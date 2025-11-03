resource "google_service_account" "sa" {
  project      = var.google_project_id
  account_id   = "${var.application_name}-sa"
  display_name = "${var.application_name} Service Account"
}

module "public-static-bucket" {
  source            = "../storage-bucket"
  name              = "django-monolith-public-static-bucket"
  google_project_id = var.google_project_id
  location          = var.location
  permissions = [
    {
      member = "allUsers"
      role   = "roles/storage.objectViewer"
    },
    {
      member = google_service_account.sa.member
      role   = "roles/storage.objectAdmin"
    }
  ]
}

module "private-upload-bucket" {
  source            = "../storage-bucket"
  name              = "django-monolith-private-upload-bucket"
  google_project_id = var.google_project_id
  location          = "europe-west4"
  permissions = [
    {
      member = google_service_account.sa.member
      role   = "roles/storage.objectAdmin"
    }
  ]
}

module "postgres_db" {
  source            = "../cloudsql"
  google_project_id = var.google_project_id
  google_region     = var.location
  instance_name     = "django-monolith-postgres"
}

resource "google_secret_manager_secret_iam_member" "secret_iam_member" {
  secret_id  = module.postgres_db.db_password_secret_id
  member     = google_service_account.sa.member
  role       = "roles/secretmanager.secretAccessor"
  depends_on = [module.postgres_db]
}

module "django-monolith" {
  source                = "../cloudrun-service"
  google_project_id     = var.google_project_id
  application_name      = var.application_name
  location              = "europe-west4"
  image_url             = "us-docker.pkg.dev/cloudrun/container/hello"
  service_account_email = google_service_account.sa.email
  depends_on = [
    module.postgres_db,
    google_secret_manager_secret_iam_member.secret_iam_member
  ]

  volumes = {
    "public-volume" = {
      gcs_bucket = module.public-static-bucket.name
    },
    "private-upload-volume" = {
      gcs_bucket = module.private-upload-bucket.name
    },
    "cloudsql" = {
      cloudsql_instances = [module.postgres_db.connection_name]
    }
  }

  volume_mounts = {
    "public-volume"         = "/app/data/public",
    "private-upload-volume" = "/app/data/private",
    "cloudsql"              = "/cloudsql"
  }

  env_vars = {
    "LOGGING_LEVEL" = "INFO"
  }

  secret_env_vars = {
    "DATABASE_PASSWORD" = {
      secret_id = module.postgres_db.db_password_secret_id
    }
  }
}
