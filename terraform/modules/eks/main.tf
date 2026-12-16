
# EKS Control Plane IAM Role & Policy
# ===================================

# Trust policy allowing EKS service to assume this role
data "aws_iam_policy_document" "eks_cluster_trust" {
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["eks.amazonaws.com"]
    }

    actions = ["sts:AssumeRole"]
  }
}

resource "aws_iam_role" "eks" {
  name               = "${local.name_prefix}-eks-cluster-role"
  assume_role_policy = data.aws_iam_policy_document.eks_cluster_trust.json

  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "eks" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
  role       = aws_iam_role.eks.name
}


# EKS Cluster (Control Plane)
# ===========================

resource "aws_eks_cluster" "this" {
  name     = var.cluster_name
  version  = var.eks_version
  role_arn = aws_iam_role.eks.arn

  vpc_config {
    # Both enabled: public for local/CI kubectl access, private so nodes talk to Control Plane internally (saves NAT cost)
    endpoint_private_access = true
    endpoint_public_access  = true

    subnet_ids = var.private_subnet_ids
  }

  # Modern EKS Access Entries API (replaces legacy aws-auth ConfigMap)
  access_config {
    authentication_mode                         = "API"
    bootstrap_cluster_creator_admin_permissions = true
  }

  tags = merge(local.common_tags, {
    Name = var.cluster_name
  })

  depends_on = [aws_iam_role_policy_attachment.eks]
}


# EKS Worker Nodes IAM Role & Policies
# ====================================

# Trust policy allowing EC2 worker nodes to assume this role
data "aws_iam_policy_document" "eks_nodes_trust" {
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }

    actions = ["sts:AssumeRole"]
  }
}

resource "aws_iam_role" "nodes" {
  name               = "${local.name_prefix}-eks-nodes-role"
  assume_role_policy = data.aws_iam_policy_document.eks_nodes_trust.json

  tags = local.common_tags
}

# Core permissions for EC2 nodes to join and communicate with EKS
resource "aws_iam_role_policy_attachment" "amazon_eks_worker_node_policy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
  role       = aws_iam_role.nodes.name
}

# Permissions for AWS VPC CNI plugin to assign VPC IPs to Pods
resource "aws_iam_role_policy_attachment" "amazon_eks_cni_policy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
  role       = aws_iam_role.nodes.name
}

# Permissions for worker nodes to pull Docker images from Amazon ECR
resource "aws_iam_role_policy_attachment" "amazon_ec2_container_registry_read_only" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
  role       = aws_iam_role.nodes.name
}

# EKS Managed Node Group
# ======================

resource "aws_eks_node_group" "general" {
  cluster_name    = aws_eks_cluster.this.name
  version         = aws_eks_cluster.this.version
  node_group_name = var.node_group_name
  node_role_arn   = aws_iam_role.nodes.arn

  # Worker nodes run in private subnets for security
  subnet_ids = var.private_subnet_ids

  capacity_type  = var.capacity_type
  instance_types = var.instance_types

  scaling_config {
    desired_size = var.desired_size
    max_size     = var.max_size
    min_size     = var.min_size
  }

  update_config {
    max_unavailable = 1
  }

  labels = {
    role = var.node_group_name
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-${var.node_group_name}-nodes"
  })

  depends_on = [
    aws_iam_role_policy_attachment.amazon_eks_worker_node_policy,
    aws_iam_role_policy_attachment.amazon_eks_cni_policy,
    aws_iam_role_policy_attachment.amazon_ec2_container_registry_read_only,
  ]

  # Allow external changes (Cluster Autoscaler) without Terraform reverting desired_size
  lifecycle {
    ignore_changes = [scaling_config[0].desired_size]
  }
}
