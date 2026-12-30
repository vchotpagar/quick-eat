# 1. VPC
resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "quick-eat-${var.environment}-vpc"
  }
}

# 2. Internet Gateway (फक्त Public Subnets साठी)
resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = {
    Name = "quick-eat-${var.environment}-igw"
  }
}

# 3. Public Subnets (ALB आणि NAT साठी)
resource "aws_subnet" "public" {
  count                   = length(var.public_subnet_cidrs)
  vpc_id                  = aws_vpc.this.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = var.azs[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name                     = "quick-eat-${var.environment}-public-${count.index + 1}"
    "kubernetes.io/role/elb" = "1"
  }
}

# 4. Private App Subnets (EKS / ECS साठी)
resource "aws_subnet" "private_app" {
  count             = length(var.private_app_subnet_cidrs)
  vpc_id            = aws_vpc.this.id
  cidr_block        = var.private_app_subnet_cidrs[count.index]
  availability_zone = var.azs[count.index]

  tags = {
    Name                              = "quick-eat-${var.environment}-private-app-${count.index + 1}"
    "kubernetes.io/role/internal-elb" = "1"
  }
}

# 5. Isolated DB Subnets (RDS साठी - इंटरनेट रस्ता अजिबात नाही!)
resource "aws_subnet" "isolated_db" {
  count             = length(var.isolated_db_subnet_cidrs)
  vpc_id            = aws_vpc.this.id
  cidr_block        = var.isolated_db_subnet_cidrs[count.index]
  availability_zone = var.azs[count.index]

  tags = {
    Name = "quick-eat-${var.environment}-isolated-db-${count.index + 1}"
  }
}

# 6. NAT Gateway (Private App मधून फक्त आउटबाउंड इंटरनेटसाठी)
resource "aws_eip" "nat" {
  domain = "vpc"
  tags = {
    Name = "quick-eat-${var.environment}-nat-eip"
  }
}

resource "aws_nat_gateway" "this" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public[0].id
  depends_on    = [aws_internet_gateway.this]

  tags = {
    Name = "quick-eat-${var.environment}-nat"
  }
}

# 7. Route Tables
# Public Route Table -> Internet Gateway
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }
  tags = { Name = "quick-eat-${var.environment}-public-rt" }
}

resource "aws_route_table_association" "public" {
  count          = length(aws_subnet.public)
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# Private App Route Table -> NAT Gateway
resource "aws_route_table" "private_app" {
  vpc_id = aws_vpc.this.id
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.this.id
  }
  tags = { Name = "quick-eat-${var.environment}-private-app-rt" }
}

resource "aws_route_table_association" "private_app" {
  count          = length(aws_subnet.private_app)
  subnet_id      = aws_subnet.private_app[count.index].id
  route_table_id = aws_route_table.private_app.id
}

# Isolated DB Route Table -> कोणताही इंटरनेट रूट नाही (फक्त VPC लोकल ट्रॅफिक)
resource "aws_route_table" "isolated_db" {
  vpc_id = aws_vpc.this.id
  tags   = { Name = "quick-eat-${var.environment}-isolated-db-rt" }
}

resource "aws_route_table_association" "isolated_db" {
  count          = length(aws_subnet.isolated_db)
  subnet_id      = aws_subnet.isolated_db[count.index].id
  route_table_id = aws_route_table.isolated_db.id
}

# 8. S3 VPC Gateway Endpoint (इंटरनेटशिवाय सुरक्षित S3 कनेक्शन)
resource "aws_vpc_endpoint" "s3" {
  vpc_id            = aws_vpc.this.id
  service_name      = "com.amazonaws.ap-south-1.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.private_app.id]

  tags = {
    Name = "quick-eat-${var.environment}-s3-endpoint"
  }
}