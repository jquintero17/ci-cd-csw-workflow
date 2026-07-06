terraform {
  required_providers {
    secureworkload = {
      source = "CiscoDevNet/secureworkload"
    }
  }
  # Update the S3 bucket (and optional DynamoDB lock table) before use.
  # Create them once with:
  #   aws s3api create-bucket --bucket cicd-demo-tfm --region us-east-1
  #   aws dynamodb create-table --table-name cicd-demo-tf-lock \
  #     --attribute-definitions AttributeName=LockID,AttributeType=S \
  #     --key-schema AttributeName=LockID,KeyType=HASH \
  #     --billing-mode PAY_PER_REQUEST
  backend "s3" {
    bucket         = "cicd-demo-tfm"
    key            = "test/state/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "cicd-demo-tf-lock"
    encrypt        = true
  }
}
provider "secureworkload" {
  api_key                  = var.api_key
  api_secret               = var.api_secret
  api_url                  = var.api_url
  disable_tls_verification = true
}
