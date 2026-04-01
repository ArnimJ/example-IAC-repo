# ------------------------------------------------------------
# S3 buckets — no cross-region replication configured
#
# VANTA TEST FAILURE: aws-s3-cross-region-replication-enabled
# "S3 backup configured for redundancy across regions (AWS)"
#
# None of the buckets below define an aws_s3_bucket_replication_configuration
# resource, so Vanta will flag each one as failing the cross-region
# replication check.
# ------------------------------------------------------------

# --- Application assets bucket ---
resource "aws_s3_bucket" "app_assets" {
  bucket = "${var.project}-${var.environment}-app-assets"

  tags = {
    Name        = "${var.project}-${var.environment}-app-assets"
    Environment = var.environment
    Project     = var.project
  }
}

resource "aws_s3_bucket_versioning" "app_assets" {
  bucket = aws_s3_bucket.app_assets.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "app_assets" {
  bucket = aws_s3_bucket.app_assets.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# No aws_s3_bucket_replication_configuration for app_assets
# → Vanta flags this bucket as failing the replication test


# --- Customer data bucket ---
resource "aws_s3_bucket" "customer_data" {
  bucket = "${var.project}-${var.environment}-customer-data"

  tags = {
    Name        = "${var.project}-${var.environment}-customer-data"
    Environment = var.environment
    Project     = var.project
    DataClass   = "sensitive"
  }
}

resource "aws_s3_bucket_versioning" "customer_data" {
  bucket = aws_s3_bucket.customer_data.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "customer_data" {
  bucket = aws_s3_bucket.customer_data.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "customer_data" {
  bucket = aws_s3_bucket.customer_data.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# No aws_s3_bucket_replication_configuration for customer_data
# → Vanta flags this bucket as failing the replication test


# --- Database backups bucket ---
resource "aws_s3_bucket" "db_backups" {
  bucket = "${var.project}-${var.environment}-db-backups"

  tags = {
    Name        = "${var.project}-${var.environment}-db-backups"
    Environment = var.environment
    Project     = var.project
    DataClass   = "critical"
  }
}

resource "aws_s3_bucket_versioning" "db_backups" {
  bucket = aws_s3_bucket.db_backups.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "db_backups" {
  bucket = aws_s3_bucket.db_backups.id

  rule {
    id     = "expire-old-backups"
    status = "Enabled"

    expiration {
      days = 90
    }

    noncurrent_version_expiration {
      noncurrent_days = 30
    }
  }
}

# No aws_s3_bucket_replication_configuration for db_backups
# → Vanta flags this bucket as failing the replication test


# --- Audit logs bucket ---
resource "aws_s3_bucket" "audit_logs" {
  bucket = "${var.project}-${var.environment}-audit-logs"

  tags = {
    Name        = "${var.project}-${var.environment}-audit-logs"
    Environment = var.environment
    Project     = var.project
  }
}

resource "aws_s3_bucket_versioning" "audit_logs" {
  bucket = aws_s3_bucket.audit_logs.id

  versioning_configuration {
    status = "Enabled"
  }
}

# No aws_s3_bucket_replication_configuration for audit_logs
# → Vanta flags this bucket as failing the replication test
