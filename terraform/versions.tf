# =============================================================================
# Terraform Versions e Provider AWS
# =============================================================================

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Backend local (padrão). Para backend remoto (S3 + DynamoDB),
  # use backend.tf.example como referência.
}

provider "aws" {
  region = var.aws_region
}
