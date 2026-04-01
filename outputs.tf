output "app_assets_bucket_name" {
  description = "Name of the application assets S3 bucket"
  value       = aws_s3_bucket.app_assets.bucket
}

output "customer_data_bucket_name" {
  description = "Name of the customer data S3 bucket"
  value       = aws_s3_bucket.customer_data.bucket
}

output "db_backups_bucket_name" {
  description = "Name of the database backups S3 bucket"
  value       = aws_s3_bucket.db_backups.bucket
}

output "audit_logs_bucket_name" {
  description = "Name of the audit logs S3 bucket"
  value       = aws_s3_bucket.audit_logs.bucket
}

output "cloudtrail_logs_bucket_name" {
  description = "Name of the CloudTrail logs S3 bucket"
  value       = aws_s3_bucket.cloudtrail_logs.bucket
}

output "cloudtrail_name" {
  description = "Name of the CloudTrail trail"
  value       = aws_cloudtrail.main.name
}

output "cloudtrail_kms_key_arn" {
  description = "ARN of the KMS key created for CloudTrail (not yet wired up)"
  value       = aws_kms_key.cloudtrail.arn
}
