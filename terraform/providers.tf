# Main AWS Provider with default tags applied across all resources
provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project     = "solar-system"
      Environment = var.env
      ManagedBy   = "Terraform"
    }
  }
}

# Helm Provider (kubernetes and exec are attributes with "=")
provider "helm" {
  kubernetes = {
    host                   = module.eks.cluster_endpoint
    cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority_data)

    exec = {
      api_version = "client.authentication.k8s.io/v1beta1"
      command     = "aws"
      args        = ["eks", "get-token", "--cluster-name", module.eks.cluster_name, "--region", var.region]
    }
  }
}
