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

# --- IAM role for S3 cross-region replication ---

data "aws_iam_policy_document" "s3_replication_assume_role" {
  statement {
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["s3.amazonaws.com"]
    }
    actions = ["sts:AssumeRole"]
  }
}

resource "aws_iam_role" "s3_replication" {
  name               = "${var.project}-${var.environment}-s3-replication"
  assume_role_policy = data.aws_iam_policy_document.s3_replication_assume_role.json

  tags = {
    Name        = "${var.project}-${var.environment}-s3-replication"
    Environment = var.environment
    Project     = var.project
  }
}

data "aws_iam_policy_document" "s3_replication" {
  statement {
    effect = "Allow"
    actions = [
      "s3:GetReplicationConfiguration",
      "s3:ListBucket",
    ]
    resources = [
      aws_s3_bucket.app_assets.arn,
      aws_s3_bucket.customer_data.arn,
      aws_s3_bucket.db_backups.arn,
      aws_s3_bucket.audit_logs.arn,
    ]
  }

  statement {
    effect = "Allow"
    actions = [
      "s3:GetObjectVersionForReplication",
      "s3:GetObjectVersionAcl",
      "s3:GetObjectVersionTagging",
    ]
    resources = [
      "${aws_s3_bucket.app_assets.arn}/*",
      "${aws_s3_bucket.customer_data.arn}/*",
      "${aws_s3_bucket.db_backups.arn}/*",
      "${aws_s3_bucket.audit_logs.arn}/*",
    ]
  }

  statement {
    effect = "Allow"
    actions = [
      "s3:ReplicateObject",
      "s3:ReplicateDelete",
      "s3:ReplicateTags",
    ]
    resources = [
      "${aws_s3_bucket.app_assets_replica.arn}/*",
      "${aws_s3_bucket.customer_data_replica.arn}/*",
      "${aws_s3_bucket.db_backups_replica.arn}/*",
      "${aws_s3_bucket.audit_logs_replica.arn}/*",
    ]
  }
}

resource "aws_iam_role_policy" "s3_replication" {
  name   = "s3-replication-policy"
  role   = aws_iam_role.s3_replication.id
  policy = data.aws_iam_policy_document.s3_replication.json
}

# --- Replica buckets (us-west-2) ---

resource "aws_s3_bucket" "app_assets_replica" {
  provider = aws.replica
  bucket   = "${var.project}-${var.environment}-app-assets-replica"

  tags = {
    Name        = "${var.project}-${var.environment}-app-assets-replica"
    Environment = var.environment
    Project     = var.project
  }
}

resource "aws_s3_bucket_versioning" "app_assets_replica" {
  provider = aws.replica
  bucket   = aws_s3_bucket.app_assets_replica.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket" "customer_data_replica" {
  provider = aws.replica
  bucket   = "${var.project}-${var.environment}-customer-data-replica"

  tags = {
    Name        = "${var.project}-${var.environment}-customer-data-replica"
    Environment = var.environment
    Project     = var.project
    DataClass   = "sensitive"
  }
}

resource "aws_s3_bucket_versioning" "customer_data_replica" {
  provider = aws.replica
  bucket   = aws_s3_bucket.customer_data_replica.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket" "db_backups_replica" {
  provider = aws.replica
  bucket   = "${var.project}-${var.environment}-db-backups-replica"

  tags = {
    Name        = "${var.project}-${var.environment}-db-backups-replica"
    Environment = var.environment
    Project     = var.project
    DataClass   = "critical"
  }
}

resource "aws_s3_bucket_versioning" "db_backups_replica" {
  provider = aws.replica
  bucket   = aws_s3_bucket.db_backups_replica.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket" "audit_logs_replica" {
  provider = aws.replica
  bucket   = "${var.project}-${var.environment}-audit-logs-replica"

  tags = {
    Name        = "${var.project}-${var.environment}-audit-logs-replica"
    Environment = var.environment
    Project     = var.project
  }
}

resource "aws_s3_bucket_versioning" "audit_logs_replica" {
  provider = aws.replica
  bucket   = aws_s3_bucket.audit_logs_replica.id
  versioning_configuration {
    status = "Enabled"
  }
}

# --- Cross-region replication configurations ---

resource "aws_s3_bucket_replication_configuration" "app_assets" {
  bucket = aws_s3_bucket.app_assets.id
  role   = aws_iam_role.s3_replication.arn

  rule {
    id     = "replicate-all"
    status = "Enabled"

    destination {
      bucket        = aws_s3_bucket.app_assets_replica.arn
      storage_class = "STANDARD"
    }
  }

  depends_on = [
    aws_s3_bucket_versioning.app_assets,
    aws_s3_bucket_versioning.app_assets_replica,
  ]
}

resource "aws_s3_bucket_replication_configuration" "customer_data" {
  bucket = aws_s3_bucket.customer_data.id
  role   = aws_iam_role.s3_replication.arn

  rule {
    id     = "replicate-all"
    status = "Enabled"

    destination {
      bucket        = aws_s3_bucket.customer_data_replica.arn
      storage_class = "STANDARD"
    }
  }

  depends_on = [
    aws_s3_bucket_versioning.customer_data,
    aws_s3_bucket_versioning.customer_data_replica,
  ]
}

resource "aws_s3_bucket_replication_configuration" "db_backups" {
  bucket = aws_s3_bucket.db_backups.id
  role   = aws_iam_role.s3_replication.arn

  rule {
    id     = "replicate-all"
    status = "Enabled"

    destination {
      bucket        = aws_s3_bucket.db_backups_replica.arn
      storage_class = "STANDARD"
    }
  }

  depends_on = [
    aws_s3_bucket_versioning.db_backups,
    aws_s3_bucket_versioning.db_backups_replica,
  ]
}

resource "aws_s3_bucket_replication_configuration" "audit_logs" {
  bucket = aws_s3_bucket.audit_logs.id
  role   = aws_iam_role.s3_replication.arn

  rule {
    id     = "replicate-all"
    status = "Enabled"

    destination {
      bucket        = aws_s3_bucket.audit_logs_replica.arn
      storage_class = "STANDARD"
    }
  }

  depends_on = [
    aws_s3_bucket_versioning.audit_logs,
    aws_s3_bucket_versioning.audit_logs_replica,
  ]
}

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
