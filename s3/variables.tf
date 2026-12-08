variable "create_log_bucket" {
  default = true
}

variable "backup_policy_tag" {
  description = "The tag used by the central backup system to identify the bucket as a backup target. If not set, the bucket will not be backed up."
  type        = string
  default     = ""
}

variable "log_bucket_name" {
  default = ""
}

variable "bucket_name" {}

variable "common_tags" {
  default = {}
}

variable "logging_bucket_policy" {
  default     = ""
  description = "Additional logging bucket policy to be added to a default policy."
}

variable "bucket_policy" {
  default     = ""
  description = "Additional bucket policy to be added to a default policy with sid AllowSSLRequestsOnly that denies non SSL requests. \"<<BUCKET_NAME>>\" will be replaced with the bucket name by this module."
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

variable "s3_data_bucket_additional_tags" {
  description = "Set of tags to be applied to the S3 bucket only"
  default     = null
}

variable "s3_logs_bucket_additional_tags" {
  description = "Set of tags to be applied to the S3 logs bucket only"
  default     = null
}

variable "lifecycle_rules" {
  description = "List of maps describing configuration of object lifecycle management for bucket"
  type        = any
  default     = []
}

variable "log_bucket_lifecycle_rules" {
  description = "List of lifecycle rules to apply to the log bucket when enabled"
  type        = any
  default     = []
}

variable "enable_log_bucket_lifecycle" {
  description = "Whether to apply lifecycle rules to the log bucket"
  type        = bool
  default     = false
}

variable "enable_request_metrics_all" {
  description = "Enable the additional request metrics for all objects in this bucket"
  default     = false
}

variable "request_metrics_filters" {
  description = "Enable the additional request metrics with filters.  Expects a map of Filter objects as documented in aws_s3_bucket_metric. Key is the filter name"
  type = map(object({
    access_point = optional(string)
    prefix       = optional(string)
    tags         = optional(map(any))
  }))
  default = {}
}

variable "bucket_versioning_status" {
  type    = string
  default = "Enabled"

  validation {
    condition     = contains(["Enabled", "Suspended", "Disabled"], var.bucket_versioning_status)
    error_message = "The versioning status must be one of these: Enabled, Suspended, Disabled."
  }
}

variable "create_account_regional_buckets" {
  description = "Set whether the created buckets should use the account regional namespace ('-{account}-{region}-an' suffix will be added to bucket names)"
  default     = false
  type        = bool
}
