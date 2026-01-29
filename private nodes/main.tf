terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.28"
    }
  }
}

provider "aws" {
  region = var.region
}

module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 21.0"

  name    = "vcluster-demo"
  kubernetes_version = "1.34"

  enable_cluster_creator_admin_permissions = true

  vpc_id     = var.vpc_id
  subnet_ids = var.subnet_ids


  endpoint_public_access  = true
  endpoint_private_access = true

  endpoint_public_access_cidrs = [
    var.allowed_ip
  ]

  eks_managed_node_groups = {
    medium = {
      instance_types = ["t3.medium"]

      desired_size = 3
      min_size     = 3
      max_size     = 3

      subnet_ids = var.subnet_ids
      
      iam_role_additional_policies = {
        ssm = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
      }
    }
  }

  tags = {
    Environment = "vcluster-private-nodes-demo"
    Terraform   = "true"
  }
}

resource "aws_eks_addon" "vpc_cni" {
  cluster_name     = module.eks.cluster_name
  addon_name       = "vpc-cni"
  addon_version    = "v1.20.4-eksbuild.1"        
  resolve_conflicts_on_update = "OVERWRITE"
}

resource "aws_eks_addon" "coredns" {
  cluster_name     = module.eks.cluster_name
  addon_name       = "coredns"
  addon_version    = "v1.12.4-eksbuild.1"
  resolve_conflicts_on_update = "OVERWRITE"
}

resource "aws_eks_addon" "kube_proxy" {
  cluster_name     = module.eks.cluster_name
  addon_name       = "kube-proxy"
  addon_version    = "v1.34.1-eksbuild.2"
  resolve_conflicts_on_update = "OVERWRITE"
}


output "cluster_name" {
  value = module.eks.cluster_name
}

output "cluster_endpoint" {
  value = module.eks.cluster_endpoint
}
