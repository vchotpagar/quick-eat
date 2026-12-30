# 1. VPC Module (10.10.0.0/16)
module "vpc" {
  source = "../../modules/vpc"

  environment              = "prod"
  vpc_cidr                 = "10.10.0.0/16"
  azs                      = ["ap-south-1a", "ap-south-1b"]
  public_subnet_cidrs      = ["10.10.1.0/24", "10.10.2.0/24"]
  private_app_subnet_cidrs = ["10.10.11.0/24", "10.10.12.0/24"]
  isolated_db_subnet_cidrs = ["10.10.21.0/24", "10.10.22.0/24"]
}

# 2. EKS Module (Private App Subnets मध्ये)
module "eks" {
  source = "../../modules/eks"

  environment            = "prod"
  vpc_id                 = module.vpc.vpc_id
  private_app_subnet_ids = module.vpc.private_app_subnet_ids
  instance_types         = ["t3.medium"]
  desired_size           = 2
  min_size               = 1
  max_size               = 4
}

# 3. Isolated RDS Module (Isolated DB Subnets मध्ये - फक्त EKS लाच ॲक्सेस)
module "rds" {
  source = "../../modules/rds"

  environment            = "prod"
  vpc_id                 = module.vpc.vpc_id
  isolated_db_subnet_ids = module.vpc.isolated_db_subnet_ids
  eks_security_group_id  = module.eks.cluster_security_group_id
  db_password            = var.db_password
  instance_class         = "db.t3.micro"
  multi_az               = false # प्रॅक्टिसनंतर खर्च वाचवण्यासाठी false (प्रॉडक्शनमध्ये true)
}

output "vpc_id" {
  value = module.vpc.vpc_id
}

output "eks_cluster_name" {
  value = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  value = module.eks.cluster_endpoint
}

output "rds_endpoint" {
  value = module.rds.db_endpoint
}