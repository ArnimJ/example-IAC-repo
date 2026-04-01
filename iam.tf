# --- AWS Support role ---
#
# Vanta test: aws-iam-support-role-created
# "A support role is created to manage incidents with AWS Support"
#
# At least one IAM role must have the AWSSupportAccess managed policy attached.

resource "aws_iam_role" "aws_support" {
  name = "${var.project}-${var.environment}-aws-support"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Name        = "${var.project}-${var.environment}-aws-support"
    Environment = var.environment
    Project     = var.project
  }
}

resource "aws_iam_role_policy_attachment" "aws_support_access" {
  role       = aws_iam_role.aws_support.name
  policy_arn = "arn:aws:iam::aws:policy/AWSSupportAccess"
}
