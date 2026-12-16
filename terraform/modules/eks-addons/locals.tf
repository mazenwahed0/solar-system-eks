# Common naming prefix and tags shared across EKS add-on resources
locals {
  name_prefix = "${var.env}-${var.cluster_name}"

  common_tags = merge(var.tags, {
    Environment = var.env
    ManagedBy   = "Terraform"
  })
}
