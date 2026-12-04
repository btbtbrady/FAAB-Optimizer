variable "project_id" {
  description = "The Google Cloud Project ID"
  type        = string
  default     = "faab-optimizer-project"
}

variable "region" {
  description = "GCP region where Cloud Run will host the service"
  type        = string
  default     = "us-central1"
}

variable "service_name" {
  description = "Name of the Google Cloud Run service"
  type        = string
  default     = "faab-optimizer"
}

variable "container_image" {
  description = "Container image URI for the packaged Streamlit app"
  type        = string
  default     = "gcr.io/faab-optimizer-project/faab-optimizer:latest"
}
