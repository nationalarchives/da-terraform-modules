locals {
  account_regional_suffix = "${data.aws_caller_identity.current.account_id}-${data.aws_region.current.region}-an"
  bucket_name             = var.create_account_regional_buckets ? "${var.bucket_name}-${local.account_regional_suffix}" : var.bucket_name

  log_bucket_count = var.create_log_bucket ? 1 : 0

  # namespaced_log_bucket_name will only be used when creating a new log bucket
  namespaced_log_bucket_name = var.create_account_regional_buckets ? "${var.bucket_name}-logs-${local.account_regional_suffix}" : "${var.bucket_name}-logs"
  log_bucket_name            = var.create_log_bucket ? local.namespaced_log_bucket_name : var.log_bucket_name

  bucket_logging_count = local.log_bucket_name != "" ? 1 : 0
  s3_data_bucket_tags  = merge(var.common_tags, var.s3_data_bucket_additional_tags)
  s3_log_bucket_tags   = merge(var.common_tags, var.s3_logs_bucket_additional_tags)
}

module "data_bucket" {
  source = "../s3_prototype"

  bucket_name                            = local.bucket_name
  common_tags                            = local.s3_data_bucket_tags
  bucket_policy                          = var.bucket_policy
  abort_incomplete_multipart_upload_days = var.abort_incomplete_multipart_upload_days
  backup_policy_tag                      = var.backup_policy_tag
  bucket_versioning_status               = var.bucket_versioning_status
  use_account_regional_namespace         = var.create_account_regional_buckets

  kms_key_arn      = var.kms_key_arn
  sns_topic_config = var.sns_topic_config
  lifecycle_rules  = var.lifecycle_rules
}

module "log_bucket" {
  count = local.log_bucket_count

  source = "../s3_logs"

  bucket_name = local.log_bucket_name
  common_tags = local.s3_log_bucket_tags
  bucket_policy = var.logging_bucket_policy == "" ? templatefile("${path.module}/templates/default_log_bucket_policy.json.tpl", {
    bucket_name     = local.bucket_name
    log_bucket_name = local.log_bucket_name
    account_id      = data.aws_caller_identity.current.account_id
  }) : var.logging_bucket_policy
  abort_incomplete_multipart_upload_days = var.abort_incomplete_multipart_upload_days
  enable_log_bucket_lifecycle            = var.enable_log_bucket_lifecycle
  log_bucket_lifecycle_rules             = var.log_bucket_lifecycle_rules
  use_account_regional_namespace         = var.create_account_regional_buckets
}

resource "aws_s3_bucket_logging" "bucket_logging" {
  count = local.bucket_logging_count

  bucket        = local.bucket_name
  target_bucket = local.log_bucket_name
  target_prefix = "${local.bucket_name}/${data.aws_caller_identity.current.account_id}/"
}

resource "aws_s3_bucket_metric" "bucket_request_metrics_all" {
  count  = var.enable_request_metrics_all == true ? 1 : 0
  bucket = module.data_bucket.s3_bucket_id
  name   = "EntireBucket"
}

resource "aws_s3_bucket_metric" "bucket_request_metrics_filter" {
  for_each = var.request_metrics_filters
  bucket   = module.data_bucket.s3_bucket_id
  name     = each.key

  filter {
    access_point = each.value.access_point
    prefix       = each.value.prefix
    tags         = each.value.tags
  }
}
