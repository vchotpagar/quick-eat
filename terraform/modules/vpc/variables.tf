variable "environment" {
  description = "Environment name (prod or dev)"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
}

variable "azs" {
  description = "Availability Zones"
  type        = list(string)
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for Public Subnets (ALB & NAT)"
  type        = list(string)
}

variable "private_app_subnet_cidrs" {
  description = "CIDR blocks for Private App Subnets (EKS / ECS)"
  type        = list(string)
}

variable "isolated_db_subnet_cidrs" {
  description = "CIDR blocks for Isolated DB Subnets (RDS - No Internet)"
  type        = list(string)
}