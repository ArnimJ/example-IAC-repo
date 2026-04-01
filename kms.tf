# ------------------------------------------------------------
# KMS key infrastructure
#
# VANTA TEST FAILURE: aws-cloudtrail-kms-encryption-enabled
# "CloudTrail logs have KMS encryption enabled (AWS)"
#
# A KMS CMK resource is defined below but it is NOT wired up to the
# CloudTrail trail in logging.tf. Because aws_cloudtrail.main omits
# the kms_key_id argument, CloudTrail log files are encrypted only
# with SSE-S3 (AES-256), not with a customer-managed KMS key.
#
# Vanta checks the CloudTrail API for a non-null KmsKeyId on every
# trail. Finding none, it flags the trail as failing this test.
# ------------------------------------------------------------

# --- Customer-managed KMS key for CloudTrail log encryption ---
resource "aws_kms_key" "cloudtrail" {
  description             = "KMS key for CloudTrail log encryption"
  deletion_window_in_days = 30
  enable_key_rotation     = true

  # MISSING: this key is never referenced by aws_cloudtrail.main
  # Adding kms_key_id = aws_kms_key.cloudtrail.arn to that resource
  # (and attaching the policy below) would fix the Vanta test.

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "EnableRootAccess"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "AllowCloudTrailEncrypt"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action   = "kms:GenerateDataKey*"
        Resource = "*"
        Condition = {
          StringLike = {
            "kms:EncryptionContext:aws:cloudtrail:arn" = "arn:aws:cloudtrail:*:${data.aws_caller_identity.current.account_id}:trail/*"
          }
        }
      },
      {
        Sid    = "AllowCloudTrailDescribeKey"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action   = "kms:DescribeKey"
        Resource = "*"
      },
      {
        Sid    = "AllowDecryptForAuthorizedUsers"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }
        Action = [
          "kms:Decrypt",
          "kms:ReEncryptFrom"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "kms:CallerAccount" = data.aws_caller_identity.current.account_id
          }
          StringLike = {
            "kms:EncryptionContext:aws:cloudtrail:arn" = "arn:aws:cloudtrail:*:${data.aws_caller_identity.current.account_id}:trail/*"
          }
        }
      }
    ]
  })

  tags = {
    Name        = "${var.project}-${var.environment}-cloudtrail-kms"
    Environment = var.environment
    Project     = var.project
  }
}

resource "aws_kms_alias" "cloudtrail" {
  name          = "alias/${var.project}-${var.environment}-cloudtrail"
  target_key_id = aws_kms_key.cloudtrail.key_id
}

data "aws_caller_identity" "current" {}
