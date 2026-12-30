# 1. DB Subnet Group (फक्त Isolated Subnets)
resource "aws_db_subnet_group" "this" {
  name       = "quick-eat-${var.environment}-db-subnet-group"
  subnet_ids = var.isolated_db_subnet_ids

  tags = {
    Name = "quick-eat-${var.environment}-db-subnet-group"
  }
}

# 2. RDS Security Group (फक्त EKS मधून port 5432 ला परवानगी)
resource "aws_security_group" "rds" {
  name        = "quick-eat-${var.environment}-rds-sg"
  description = "Allow PostgreSQL access ONLY from EKS cluster"
  vpc_id      = var.vpc_id

  ingress {
    description     = "PostgreSQL from EKS"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [var.eks_security_group_id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "quick-eat-${var.environment}-rds-sg"
  }
}

# 3. RDS PostgreSQL Instance (Encrypted, Private, No Public Access)
resource "aws_db_instance" "this" {
  identifier             = "quick-eat-${var.environment}-db"
  engine                 = "postgres"
  engine_version         = "16.3"
  instance_class         = var.instance_class
  allocated_storage      = 20
  storage_encrypted      = true
  db_name                = var.db_name
  username               = var.db_username
  password               = var.db_password
  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.rds.id]
  publicly_accessible    = false
  multi_az               = var.multi_az
  skip_final_snapshot    = true # प्रॅक्टिसनंतर सहज destroy करण्यासाठी

  tags = {
    Name = "quick-eat-${var.environment}-rds"
  }
}