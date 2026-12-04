# Versões mínimas, provider e backend do projeto Moodle AWS (design.md, seção 5).
# Região fixa em us-east-1 (AWS Learner Lab).

terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Backend local: o estado fica em terraform.tfstate, ignorado pelo git (R8).
  backend "local" {
    path = "terraform.tfstate"
  }
}

provider "aws" {
  region = "us-east-1"
}
