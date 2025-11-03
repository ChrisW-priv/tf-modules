terraform {
  backend "gcs" {
    bucket = "tf-state-girl-test-project"
    prefix = "terraform/state"
  }
}
