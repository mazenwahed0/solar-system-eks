# 1. VPC & Networking Module
module "vpc" {
  source = "./modules/vpc"

  env                  = var.env
  cluster_name         = var.cluster_name
  vpc_cidr             = var.vpc_cidr
  azs                  = var.azs
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  tags                 = var.tags
}

# 2. EKS Cluster & Managed Node Group Module
module "eks" {
  source = "./modules/eks"

  env                = var.env
  cluster_name       = var.cluster_name
  eks_version        = var.eks_version
  private_subnet_ids = module.vpc.private_subnet_ids
  instance_types     = var.instance_types
  desired_size       = var.desired_size
  min_size           = var.min_size
  max_size           = var.max_size
  tags               = var.tags
}

# 3. EKS Add-ons Module (Metrics Server, Pod Identity, Cluster Autoscaler, AWS LBC)
module "eks_addons" {
  source = "./modules/eks-addons"

  env          = var.env
  region       = var.region
  cluster_name = module.eks.cluster_name
  vpc_id       = module.vpc.vpc_id
  tags         = var.tags

  # Wait until both the EKS control plane and worker nodes are ready before installing Helm charts
  depends_on = [module.eks]
}
