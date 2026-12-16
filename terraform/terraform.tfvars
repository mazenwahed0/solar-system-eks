env          = "dev"
region       = "us-east-1"
cluster_name = "solar-system"
eks_version  = "1.37"

vpc_cidr             = "10.0.0.0/16"
azs                  = ["us-east-1a", "us-east-1b"]
public_subnet_cidrs  = ["10.0.0.0/19", "10.0.32.0/19"]
private_subnet_cidrs = ["10.0.64.0/19", "10.0.96.0/19"]

# t3.medium is cost-efficient for dev environment while still fitting EKS system pods + app
instance_types = ["t3.medium"]
desired_size   = 1
min_size       = 1
max_size       = 3

tags = {
  Owner = "Mazen"
}
