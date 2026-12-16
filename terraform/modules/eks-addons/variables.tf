variable "env" {
  description = "Environment name (e.g., dev, staging, prod)"
  type        = string
}

variable "region" {
  description = "AWS region where the EKS cluster is deployed"
  type        = string
}

variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC where the EKS cluster is deployed (required by AWS LBC)"
  type        = string
}

# Leave null to automatically install the latest compatible version, or pin a verified version in terraform.tfvars
variable "pod_identity_addon_version" {
  description = "Version of the eks-pod-identity-agent add-on (null = latest compatible)"
  type        = string
  default     = null
}

variable "metrics_server_chart_version" {
  description = "Helm chart version for metrics-server (null = latest)"
  type        = string
  default     = null
}

variable "cluster_autoscaler_chart_version" {
  description = "Helm chart version for cluster-autoscaler (null = latest)"
  type        = string
  default     = null
}

variable "aws_lbc_chart_version" {
  description = "Helm chart version for aws-load-balancer-controller (null = latest)"
  type        = string
  default     = null
}

variable "tags" {
  description = "Additional tags to apply to all resources"
  type        = map(string)
  default     = {}
}
