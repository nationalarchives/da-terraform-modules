variable "attach_s3_policy" {
  description = "Whether to attach s3 bucket policy built by the inputted bucket_policy and default policies or not. Only expected to be false if the full bucket policy cannot be passesd in due to a circular dependency"
  type        = bool
  default     = true
}

variable "backup_policy_tag" {
  description = "The tag used by the central backup system to identify the bucket as a backup target. If not set, the bucket will not be backed up."
  type        = string
  default     = ""
}

variable "bucket_name" {}

variable "common_tags" {
  default = {}
}

variable "bucket_policy" {
  default     = ""
  description = "Policy to apply to the bucket. \"<<BUCKET_NAME>>\" will be replaced with the bucket name by this module."
}

variable "sns_topic_config" {
  type    = map(string)
  default = {}
}

variable "kms_key_arn" {
  default = null
}

variable "abort_incomplete_multipart_upload_days" {
  description = "The number of days to keep an incomplete multipart upload before it is deleted"
  default     = 7
}

variable "lifecycle_rules" {
  description = "List of maps describing configuration of object lifecycle management for bucket"
  type        = any
  default     = []
}

variable "bucket_versioning_status" {
  type    = string
  default = "Enabled"

  validation {
    condition     = contains(["Enabled", "Suspended", "Disabled"], var.bucket_versioning_status)
    error_message = "The versioning status must be one of these: Enabled, Suspended, Disabled."
  }
}

variable "log_bucket_lifecycle_rules" {
  description = "List of maps describing configuration of object lifecycle management for the activity log buckets"
  type        = any
  default     = []
}

variable "enable_log_bucket_lifecycle" {
  description = "Whether to apply log bucket lifecycle rules to this bucket"
  type        = bool
  default     = false
}

variable "create_log_bucket" {
  default = true
}

variable "apply_resource" {
  description = "use to conditionally apply resource from the calling module"
  default     = true
}

variable "use_account_regional_namespace" {
  description = "The bucket name uses the account regional namespace"
  default     = false
  type        = bool
}
