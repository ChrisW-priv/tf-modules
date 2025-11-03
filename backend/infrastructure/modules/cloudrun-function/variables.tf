variable "google_project_id" {
  description = "The GCP project ID."
  type        = string
}

variable "location" {
  type        = string
  description = "The location of the storage bucket."
}

variable "name" {
  type        = string
  description = "The name of the function."
}

variable "description" {
  type        = string
  description = "The description of the function."
  default     = ""
}

variable "runtime" {
  type        = string
  description = "The runtime of the function."
  default     = "python313"
}

variable "entry_point" {
  type        = string
  description = "The entry point of the function."
  default     = "main"
}

variable "function_directory" {
  type        = string
  description = "The directory containing the function source code."
}

variable "available_memory" {
  type        = string
  description = "The available memory for the function."
  default     = "256Mi"
}

variable "environment_variables" {
  type        = map(string)
  description = "The environment variables for the function."
}

variable "service_account_email" {
  type        = string
  description = "Service account email used by the Cloud Function."
}

variable "event_trigger" {
  description = "(Optional) Event trigger configuration"
  type = object({
    event_type     = string
    trigger_region = optional(string)
    retry_policy   = optional(string)
    event_filters = optional(list(object({
      attribute = string
      value     = string
      operator  = optional(string)
    })))
  })
  default = null
}
