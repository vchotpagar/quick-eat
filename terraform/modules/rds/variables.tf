variable "environment" {
  description = "Environment name (prod or dev)"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID"
  type        = string
}

variable "isolated_db_subnet_ids" {
  description = "Isolated DB Subnet IDs (No internet access)"
  type        = list(string)
}

variable "eks_security_group_id" {
  description = "Security Group ID of the EKS Cluster allowed to access RDS"
  type        = string
}

variable "db_name" {
  type    = string
  default = "quickeat"
}

variable "db_username" {
  type    = string
  default = "quickeatadmin"
}

variable "db_password" {
  description = "Database master password (in prod, inject via Secrets Manager/TF_VAR)"
  type        = string
  sensitive   = true
}

variable "instance_class" {
  type    = string
  default = "db.t3.micro"
}

variable "multi_az" {
  type    = bool
  default = false
}