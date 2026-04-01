variable "primary_region" {
  description = "Primary AWS region for S3 buckets"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Deployment environment (e.g. dev, staging, prod)"
  type        = string
  default     = "prod"
}

variable "project" {
  description = "Project name used for resource naming and tagging"
  type        = string
  default     = "acme"
}

variable "replica_region" {
  description = "AWS region for cross-region replication destination buckets"
  type        = string
  default     = "us-west-2"
}
