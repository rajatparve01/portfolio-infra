terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Recommended: store state remotely instead of locally so Jenkins
  # and your laptop always see the same state.
  # Uncomment and create this S3 bucket + DynamoDB table once, manually,
  # before using this backend.
  #
  # backend "s3" {
  #   bucket         = "your-terraform-state-bucket"
  #   key            = "portfolio-infra/terraform.tfstate"
  #   region         = "ap-south-1"
  #   dynamodb_table = "terraform-locks"
  #   encrypt        = true
  # }
}

provider "aws" {
  region = var.aws_region
}
