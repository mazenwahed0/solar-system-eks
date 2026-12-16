
# VPC & Internet Gateway
# ======================

resource "aws_vpc" "this" {
  # Wide CIDR range (e.g., 10.0.0.0/16) so it doesn't clash with other VPCs (in case of VPC Peering or Site-to-Site VPN)
  cidr_block = var.vpc_cidr

  # Required for some EKS add-ons (EFS CSI driver & Client VPN)
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-vpc"
  })
}

# Internet Gateway to allow outbound/inbound internet traffic for public subnets
resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-igw"
  })
}


# Subnets (Public & Private)
# ==========================

# Public subnets for NAT Gateway and internet-facing Load Balancers (ALB/NLB)
resource "aws_subnet" "public" {
  count = length(var.public_subnet_cidrs)

  vpc_id                  = aws_vpc.this.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = var.azs[count.index]
  map_public_ip_on_launch = true

  tags = merge(local.common_tags, {
    Name                                        = "${local.name_prefix}-public-${var.azs[count.index]}"
    "kubernetes.io/role/elb"                    = "1" # Required for AWS LBC to discover public subnets for internet-facing ALBs
    "kubernetes.io/cluster/${var.cluster_name}" = "owned"
  })
}

# Private subnets for EKS Control Plane ENIs and Worker Nodes
resource "aws_subnet" "private" {
  count = length(var.private_subnet_cidrs)

  vpc_id            = aws_vpc.this.id
  cidr_block        = var.private_subnet_cidrs[count.index]
  availability_zone = var.azs[count.index]

  tags = merge(local.common_tags, {
    Name                                        = "${local.name_prefix}-private-${var.azs[count.index]}"
    "kubernetes.io/role/internal-elb"           = "1" # Required for internal load balancers
    "kubernetes.io/cluster/${var.cluster_name}" = "owned"
  })
}


# NAT Gateway (Single NAT for cost optimization)
# ==============================================

# Elastic IP allocated for the NAT Gateway
resource "aws_eip" "nat" {
  domain = "vpc"

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-nat-eip"
  })
}

# NAT Gateway placed in the first public subnet so private nodes can reach the internet (e.g., pull container images)
resource "aws_nat_gateway" "this" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public[0].id

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-nat-gw"
  })

  # To ensure proper ordering, it is recommended to add an explicit dependency
  # on the Internet Gateway for the VPC.
  depends_on = [aws_internet_gateway.this]
}


# Route Tables & Associations
# ===========================

# Public route table routing external traffic to the Internet Gateway
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-public-rt"
  })
}

resource "aws_route_table_association" "public" {
  count = length(aws_subnet.public)

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# Private route table routing outbound traffic through the NAT Gateway
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.this.id
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-private-rt"
  })
}

resource "aws_route_table_association" "private" {
  count = length(aws_subnet.private)

  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}
