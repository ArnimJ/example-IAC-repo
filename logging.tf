# ------------------------------------------------------------
# Logging infrastructure
#
# VANTA TEST FAILURE: logs-centrally-stored-config
# "S3 server access logs enabled"
#
# This test requires at least one of:
#   (a) aws_s3_bucket_logging on S3 buckets pointing to a central log bucket, OR
#   (b) an aws_cloudtrail with S3 data events enabled
#
# Neither is configured below:
#   - The CloudTrail resource exists but has no event_selector for S3 data events
#   - No aws_s3_bucket_logging resource is defined for any bucket
#
# Vanta will flag this account as failing the centralized logging check.
# ------------------------------------------------------------

# --- CloudTrail (management events only, no S3 data events) ---
resource "aws_cloudtrail" "main" {
  name                          = "${var.project}-${var.environment}-trail"
  s3_bucket_name                = aws_s3_bucket.cloudtrail_logs.bucket
  include_global_service_events = true
  is_multi_region_trail         = true
  enable_log_file_validation    = true

  kms_key_id = aws_kms_key.cloudtrail.arn

  tags = {
    Name        = "${var.project}-${var.environment}-trail"
    Environment = var.environment
    Project     = var.project
  }
}

# --- Dedicated bucket for CloudTrail logs ---
resource "aws_s3_bucket" "cloudtrail_logs" {
  bucket = "${var.project}-${var.environment}-cloudtrail-logs"

  tags = {
    Name        = "${var.project}-${var.environment}-cloudtrail-logs"
    Environment = var.environment
    Project     = var.project
  }
}

resource "aws_s3_bucket_versioning" "cloudtrail_logs" {
  bucket = aws_s3_bucket.cloudtrail_logs.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "cloudtrail_logs" {
  bucket = aws_s3_bucket.cloudtrail_logs.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "cloudtrail_logs" {
  bucket = aws_s3_bucket.cloudtrail_logs.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_policy" "cloudtrail_logs" {
  bucket = aws_s3_bucket.cloudtrail_logs.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AWSCloudTrailAclCheck"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action   = "s3:GetBucketAcl"
        Resource = aws_s3_bucket.cloudtrail_logs.arn
      },
      {
        Sid    = "AWSCloudTrailWrite"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action   = "s3:PutObject"
        Resource = "${aws_s3_bucket.cloudtrail_logs.arn}/AWSLogs/*"
        Condition = {
          StringEquals = {
            "s3:x-amz-acl" = "bucket-owner-full-control"
          }
        }
      }
    ]
  })
}

# --- S3 server access logging ---

resource "aws_s3_bucket_logging" "app_assets" {
  bucket        = aws_s3_bucket.app_assets.id
  target_bucket = aws_s3_bucket.cloudtrail_logs.id
  target_prefix = "s3-access-logs/app-assets/"
}

resource "aws_s3_bucket_logging" "customer_data" {
  bucket        = aws_s3_bucket.customer_data.id
  target_bucket = aws_s3_bucket.cloudtrail_logs.id
  target_prefix = "s3-access-logs/customer-data/"
}

resource "aws_s3_bucket_logging" "db_backups" {
  bucket        = aws_s3_bucket.db_backups.id
  target_bucket = aws_s3_bucket.cloudtrail_logs.id
  target_prefix = "s3-access-logs/db-backups/"
}
