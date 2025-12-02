terraform {
  required_version = ">= 1.0"
  
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.23"
    }
  }
}

provider "aws" {
  region = var.aws_region
  
  default_tags {
    tags = var.tags
  }
}

# VPC Module
module "vpc" {
  source = "./modules/vpc"
  
  project_name       = var.project_name
  vpc_cidr          = var.vpc_cidr
  availability_zones = var.availability_zones
}

# IAM Module
module "iam" {
  source = "./modules/iam"
  
  project_name = var.project_name
  ecr_repo_arn = module.ecr.repository_arn
}

# EKS Module
module "eks" {
  source = "./modules/eks"
  
  project_name        = var.project_name
  cluster_version     = var.eks_cluster_version
  vpc_id             = module.vpc.vpc_id
  private_subnet_ids = module.vpc.private_subnet_ids
  node_instance_type = var.node_instance_type
  node_desired_size  = var.node_desired_size
  node_min_size      = var.node_min_size
  node_max_size      = var.node_max_size
}

# ECR Module
module "ecr" {
  source = "./modules/ecr"
  
  project_name = var.project_name
}

# RDS Module
module "rds" {
  source = "./modules/rds"
  
  project_name       = var.project_name
  vpc_id            = module.vpc.vpc_id
  private_subnet_ids = module.vpc.private_subnet_ids
  eks_security_group_id = module.eks.node_security_group_id
  instance_class    = var.db_instance_class
  db_name          = var.db_name
  db_username      = var.db_username
  db_password      = var.db_password
}

# CodePipeline Module
module "codepipeline" {
  source = "./modules/codepipeline"
  
  project_name       = var.project_name
  aws_region        = var.aws_region
  ecr_repository_url = module.ecr.repository_url
  ecr_repository_name = module.ecr.repository_name
  eks_cluster_name  = module.eks.cluster_name
  codebuild_role_arn = module.iam.codebuild_role_arn
  codepipeline_role_arn = module.iam.codepipeline_role_arn
  github_token      = var.github_token
  github_repo_owner = var.github_repo_owner
  github_repo_name  = var.github_repo_name
  github_branch     = var.github_branch
}

# Configure kubectl provider
provider "kubernetes" {
  host                   = module.eks.cluster_endpoint
  cluster_ca_certificate = base64decode(module.eks.cluster_ca_certificate)
  
  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args = [
      "eks",
      "get-token",
      "--cluster-name",
      module.eks.cluster_name,
      "--region",
      var.aws_region
    ]
  }
}
