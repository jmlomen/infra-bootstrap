
# IAM OIDC resource for GitHub Actions
resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

# ECS uses this service-linked role to manage ECS services.
resource "aws_iam_service_linked_role" "ecs" {
  aws_service_name = "ecs.amazonaws.com"
}

# Execution role for Lambda functions deployed from application repositories.
resource "aws_iam_role" "lambda_execution" {
  name = "lambda-execution"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_role_policy" "lambda_sales_data_read" {
  name = "lambda-sales-data-read"
  role = aws_iam_role.lambda_execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "s3:GetObject"
        Resource = "arn:aws:s3:::tailwind-landing-page-skinkandy-data-715831355634/skinkandy-test-data/bronze/latest/sales.jsonl"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "lambda_basic_execution" {
  role       = aws_iam_role.lambda_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

output "lambda_execution_role_arn" {
  description = "IAM role ARN for Lambda functions deployed from application repositories."
  value       = aws_iam_role.lambda_execution.arn
}

# Terraform-managed S3 bucket for remote state storage
resource "aws_s3_bucket" "tfstate" {
  bucket = "tfstate-jmlomen-main"
}

resource "aws_s3_bucket_versioning" "tfstate_versioning" {
  bucket = aws_s3_bucket.tfstate.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "tfstate_encryption" {
  bucket = aws_s3_bucket.tfstate.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "tfstate_block" {
  bucket = aws_s3_bucket.tfstate.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Terraform backend configuration for S3 remote state
terraform {
  backend "s3" {
    bucket  = "tfstate-jmlomen-main"
    key     = "global/terraform.tfstate"
    region  = "ap-southeast-2"
    encrypt = true
  }
}


