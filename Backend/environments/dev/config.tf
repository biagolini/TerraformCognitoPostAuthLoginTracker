terraform {
  backend "s3" {
    bucket  = "terraform-state-infra-primepag-staging"
    key     = "post-auth-login-tracker-poc/dev/terraform.tfstate"
    region  = "ca-central-1"
    profile = "CL031-HML"

  }
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.0"
    }
  }
}

provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile

  default_tags {
    tags = local.tags
  }
}
