variable "project" {
  description = "abbreviation for the project, e.g. tdr, forms the first part of the certificate name"
  type        = string
}

variable "function" {
  description = "forms the second part of the certificate name, eg. jenkins"
  type        = string
}

variable "common_tags" {
  description = "tags used across the project"
  default     = {}
}

variable "domain_name" {
  description = "domain name to include in certificate, e.g. app.example.com"
  type        = string
}

variable "environment" {
  description = "Name of the project environment, eg prod"
  type        = string
}

variable "validity_period_hours" {
  description = "Validity period for certificate in hours, defaults to 14 days"
  type        = number
  default     = 336
}