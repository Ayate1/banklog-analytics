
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

variable "source_image" {
  description = "Docker image URI for the Source API"
  type        = string
  default     = null
}

variable "banking_release" {
  description = "Banking simulator release"
  type        = number
  default     = 1

  validation {
    condition     = contains([1, 2], var.banking_release)
    error_message = "Banking release must be 1 or 2."
  }
}

