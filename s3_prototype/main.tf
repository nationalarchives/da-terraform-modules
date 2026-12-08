locals {
  # Omit the namespace to use AWS's global default and avoid replacing buckets
  # whose state predates the attribute when planning without refresh.
  bucket_namespace        = var.use_account_regional_namespace ? "account-regional" : null
  account_regional_suffix = "${data.aws_caller_identity.current.account_id}-${data.aws_region.current.region}-an"

  has_log_bucket_suffix = var.use_account_regional_namespace ? endswith(var.bucket_name, "-logs-${local.account_regional_suffix}") : endswith(var.bucket_name, "-logs")

  name_has_valid_length = length(var.bucket_name) <= 63
}

resource "aws_s3_bucket" "bucket" {
  bucket           = var.bucket_name
  bucket_namespace = local.bucket_namespace
  tags = merge(
    var.common_tags,
    tomap(
      { "Name" = var.bucket_name, "BackupPolicy" = var.backup_policy_tag }
    )
  )

  lifecycle {
    # Gives clearer log error if bucket name exceeds 63 characters
    precondition {
      condition     = local.name_has_valid_length
      error_message = "The bucket name must not exceed 63 characters"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "bucket_public_access" {
  bucket                  = aws_s3_bucket.bucket.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "encryption_configuration" {
  bucket = aws_s3_bucket.bucket.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = var.kms_key_arn == null ? "AES256" : "aws:kms"
      kms_master_key_id = var.kms_key_arn
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_versioning" "versioning" {
  bucket = aws_s3_bucket.bucket.id
  versioning_configuration {
    status = var.bucket_versioning_status
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "delete_incomplete_multipart_uploads" {
  bucket = aws_s3_bucket.bucket.id
  rule {
    id     = "delete-incomplete-multipart-uploads"
    status = "Enabled"
    abort_incomplete_multipart_upload {
      days_after_initiation = var.abort_incomplete_multipart_upload_days
    }
  }

  dynamic "rule" {
    for_each = var.lifecycle_rules
    iterator = rule
    content {
      id     = rule.value.id
      status = rule.value.status

      dynamic "transition" {
        for_each = length(keys(lookup(rule.value, "transition", {}))) == 0 ? [] : [rule.value.transition]
        content {
          date          = lookup(transition.value, "date", null)
          days          = lookup(transition.value, "days", null)
          storage_class = transition.value.storage_class
        }
      }

      dynamic "expiration" {
        for_each = length(keys(lookup(rule.value, "expiration", {}))) == 0 ? [] : [rule.value.expiration]
        content {
          date                         = lookup(expiration.value, "date", null)
          days                         = lookup(expiration.value, "days", null)
          expired_object_delete_marker = lookup(expiration.value, "expired_object_delete_marker", null)
        }
      }

      dynamic "noncurrent_version_expiration" {
        for_each = length(keys(lookup(rule.value, "noncurrent_version_expiration", {}))) == 0 ? [] : [rule.value.noncurrent_version_expiration]
        content {
          noncurrent_days           = lookup(noncurrent_version_expiration.value, "noncurrent_days", null)
          newer_noncurrent_versions = lookup(noncurrent_version_expiration.value, "newer_noncurrent_versions", null)
        }
      }

      dynamic "filter" {
        for_each = length(keys(lookup(rule.value, "filter", {}))) == 0 ? [] : [rule.value.filter]
        content {
          prefix                   = lookup(filter.value, "prefix", null)
          object_size_greater_than = lookup(filter.value, "object_size_greater_than", null)
          object_size_less_than    = lookup(filter.value, "object_size_less_than", null)
          dynamic "tag" {
            for_each = length(keys(lookup(filter.value, "tag", {}))) == 0 ? [] : [filter.value.tag]
            content {
              key   = lookup(tag.value, "key")
              value = lookup(tag.value, "value")
            }
          }
        }
      }
    }
  }

  dynamic "rule" {
    for_each = var.enable_log_bucket_lifecycle && var.apply_resource && local.has_log_bucket_suffix ? var.log_bucket_lifecycle_rules : []
    iterator = rule
    content {
      id     = rule.value.id
      status = rule.value.status

      dynamic "expiration" {

        for_each = length(keys(lookup(rule.value, "expiration", {}))) == 0 ? [] : [rule.value.expiration]
        content {
          date                         = lookup(expiration.value, "date", null)
          days                         = lookup(expiration.value, "days", null)
          expired_object_delete_marker = lookup(expiration.value, "expired_object_delete_marker", null)

        }
      }
      dynamic "noncurrent_version_expiration" {
        for_each = length(keys(lookup(rule.value, "noncurrent_version_expiration", {}))) == 0 ? [] : [rule.value.noncurrent_version_expiration]
        content {
          noncurrent_days           = lookup(noncurrent_version_expiration.value, "noncurrent_days", null)
          newer_noncurrent_versions = lookup(noncurrent_version_expiration.value, "newer_noncurrent_versions", null)
        }
      }
    }
  }
}

data "aws_iam_policy_document" "policy_document" {
  source_policy_documents = var.bucket_policy == "" ? [
    templatefile(
      "${path.module}/templates/default_bucket_policy.json.tpl",
      {
        bucket_name = var.bucket_name
      }
    )
    ] : [
    var.bucket_policy,
    templatefile(
      "${path.module}/templates/default_bucket_policy.json.tpl",
      {
        bucket_name = var.bucket_name
      }
    )
  ]
}

resource "aws_s3_bucket_policy" "bucket_policy" {
  count      = var.attach_s3_policy ? 1 : 0
  bucket     = aws_s3_bucket.bucket.id
  policy     = replace(data.aws_iam_policy_document.policy_document.json, "<<BUCKET_NAME>>", aws_s3_bucket.bucket.id)
  depends_on = [aws_s3_bucket_public_access_block.bucket_public_access]
}

resource "aws_s3_bucket_notification" "bucket_notification" {
  for_each = var.sns_topic_config
  bucket   = aws_s3_bucket.bucket.id

  topic {
    topic_arn = each.value
    events    = [each.key]
  }
}

