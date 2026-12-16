terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }

    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.0"
    }
  }

  # Terraform >= 1.10 for S3 native state locking (use_lockfile = true)
  required_version = ">= 1.10.0"
}
