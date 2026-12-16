# Common naming prefix and default tags shared across all VPC resources
locals {
  name_prefix = "${var.env}-${var.cluster_name}"

  common_tags = merge(var.tags, {
    Environment = var.env
    ManagedBy   = "Terraform"
  })
}
