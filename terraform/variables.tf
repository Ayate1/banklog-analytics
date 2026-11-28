
variable "project_id" {
  description = "Google Cloud project ID"
  type        = string
}

variable "region" {
  description = "Google Cloud region"
  type        = string
  default     = "europe-west9"

  validation {
    condition     = var.region == "europe-west9"
    error_message = "The project must use the Paris region."
  }
}

variable "allow_data_destroy" {
  description = "Allow deletion of stored data during cleanup"
  type        = bool
  default     = false
}

variable "enable_composer" {
  description = "Enable Cloud Composer for the final demonstration"
  type        = bool
  default     = false
}
