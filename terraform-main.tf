# Terraform Configuration para Abstergo Industries
# ============================================
# Este arquivo configura a infraestrutura AWS para a plataforma de farmácia

# ============================================
# PROVIDER E CONFIGURAÇÕES GERAIS
# ============================================

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "Abstergo-Pharmacy"
      Environment = var.environment
      ManagedBy   = "Terraform"
      CreatedAt   = timestamp()
    }
  }
}

# ============================================
# VPC E NETWORKING
# ============================================

resource "aws_vpc" "pharmacy_vpc" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "pharmacy-vpc"
  }
}

# Internet Gateway
resource "aws_internet_gateway" "pharmacy_igw" {
  vpc_id = aws_vpc.pharmacy_vpc.id

  tags = {
    Name = "pharmacy-igw"
  }
}

# Public Subnets (para ALB e NAT Gateway)
resource "aws_subnet" "public_subnets" {
  count                   = length(var.public_subnets_cidr)
  vpc_id                  = aws_vpc.pharmacy_vpc.id
  cidr_block              = var.public_subnets_cidr[count.index]
  availability_zone       = data.aws_availability_zones.available.names[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name = "public-subnet-${count.index + 1}"
  }
}

# Private Subnets (para EC2 e RDS)
resource "aws_subnet" "private_subnets" {
  count             = length(var.private_subnets_cidr)
  vpc_id            = aws_vpc.pharmacy_vpc.id
  cidr_block        = var.private_subnets_cidr[count.index]
  availability_zone = data.aws_availability_zones.available.names[count.index % length(data.aws_availability_zones.available.names)]

  tags = {
    Name = "private-subnet-${count.index + 1}"
  }
}

# Data source para AZs disponíveis
data "aws_availability_zones" "available" {
  state = "available"
}

# ============================================
# SECURITY GROUPS
# ============================================

# Security Group para ALB
resource "aws_security_group" "alb_sg" {
  name        = "alb-sg"
  description = "Security group para Application Load Balancer"
  vpc_id      = aws_vpc.pharmacy_vpc.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "alb-sg"
  }
}

# Security Group para EC2
resource "aws_security_group" "ec2_sg" {
  name        = "ec2-sg"
  description = "Security group para instâncias EC2"
  vpc_id      = aws_vpc.pharmacy_vpc.id

  # Acesso da ALB
  ingress {
    from_port       = 3000
    to_port         = 3000
    protocol        = "tcp"
    security_groups = [aws_security_group.alb_sg.id]
  }

  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb_sg.id]
  }

  ingress {
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    security_groups = [aws_security_group.alb_sg.id]
  }

  # SSH (opcional - para debug)
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.admin_ip]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "ec2-sg"
  }
}

# Security Group para RDS
resource "aws_security_group" "rds_sg" {
  name        = "rds-sg"
  description = "Security group para RDS PostgreSQL"
  vpc_id      = aws_vpc.pharmacy_vpc.id

  # Acesso apenas das instâncias EC2
  ingress {
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.ec2_sg.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "rds-sg"
  }
}

# ============================================
# APPLICATION LOAD BALANCER (ALB)
# ============================================

resource "aws_lb" "pharmacy_alb" {
  name               = "pharmacy-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb_sg.id]
  subnets            = aws_subnet.public_subnets[*].id

  enable_deletion_protection = false

  tags = {
    Name = "pharmacy-alb"
  }
}

# Target Group para ALB
resource "aws_lb_target_group" "pharmacy_tg" {
  name        = "pharmacy-tg"
  port        = 3000
  protocol    = "HTTP"
  vpc_id      = aws_vpc.pharmacy_vpc.id
  target_type = "instance"

  health_check {
    healthy_threshold   = 2
    unhealthy_threshold = 2
    timeout             = 3
    interval            = 30
    path                = "/health"
    matcher             = "200"
  }

  tags = {
    Name = "pharmacy-tg"
  }
}

# ALB Listener
resource "aws_lb_listener" "pharmacy_listener" {
  load_balancer_arn = aws_lb.pharmacy_alb.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.pharmacy_tg.arn
  }
}

# ============================================
# EC2 LAUNCH TEMPLATE E AUTO SCALING
# ============================================

resource "aws_launch_template" "pharmacy_lt" {
  name_prefix = "pharmacy-lt-"
  image_id    = data.aws_ami.amazon_linux_2.id
  instance_type = var.instance_type

  vpc_security_group_ids = [aws_security_group.ec2_sg.id]

  user_data = base64encode(templatefile("${path.module}/user_data.sh", {
    NODE_ENV = var.environment
  }))

  iam_instance_profile {
    name = aws_iam_instance_profile.ec2_profile.name
  }

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "pharmacy-instance"
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

# AMI mais recente do Amazon Linux 2
data "aws_ami" "amazon_linux_2" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }
}

# Auto Scaling Group
resource "aws_autoscaling_group" "pharmacy_asg" {
  name                = "pharmacy-asg"
  vpc_zone_identifier = aws_subnet.private_subnets[*].id
  target_group_arns   = [aws_lb_target_group.pharmacy_tg.arn]

  min_size         = var.min_instances
  max_size         = var.max_instances
  desired_capacity = var.desired_instances

  health_check_type         = "ELB"
  health_check_grace_period = 300

  launch_template {
    id      = aws_launch_template.pharmacy_lt.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "pharmacy-asg-instance"
    propagate_at_launch = true
  }

  lifecycle {
    create_before_destroy = true
  }
}

# ============================================
# RDS POSTGRESQL
# ============================================

# DB Subnet Group
resource "aws_db_subnet_group" "pharmacy_db_subnet" {
  name       = "pharmacy-db-subnet"
  subnet_ids = aws_subnet.private_subnets[*].id

  tags = {
    Name = "pharmacy-db-subnet-group"
  }
}

# RDS Instance
resource "aws_db_instance" "pharmacy_db" {
  identifier             = var.db_identifier
  engine                 = "postgres"
  engine_version         = var.db_engine_version
  instance_class         = var.db_instance_class
  allocated_storage      = var.db_allocated_storage
  storage_type           = "gp3"
  storage_encrypted      = true

  db_name  = var.db_name
  username = var.db_username
  password = var.db_password

  db_subnet_group_name   = aws_db_subnet_group.pharmacy_db_subnet.name
  vpc_security_group_ids = [aws_security_group.rds_sg.id]

  multi_az               = true
  publicly_accessible    = false
  skip_final_snapshot    = false
  final_snapshot_identifier = "pharmacy-db-final-snapshot-${formatdate("YYYY-MM-DD-hhmm", timestamp())}"

  backup_retention_period = 35
  backup_window           = "03:00-04:00"
  maintenance_window      = "mon:04:00-mon:05:00"

  enable_cloudwatch_logs_exports = ["postgresql"]
  deletion_protection            = true

  tags = {
    Name = "pharmacy-db"
  }
}

# ============================================
# S3 BUCKETS
# ============================================

# S3 Bucket para Imagens
resource "aws_s3_bucket" "pharmacy_images" {
  bucket = "abstergo-pharmacy-images-${data.aws_caller_identity.current.account_id}"

  tags = {
    Name = "pharmacy-images"
  }
}

resource "aws_s3_bucket_versioning" "pharmacy_images_versioning" {
  bucket = aws_s3_bucket.pharmacy_images.id

  versioning_configuration {
    status = "Enabled"
  }
}

# S3 Bucket para Documentos
resource "aws_s3_bucket" "pharmacy_docs" {
  bucket = "abstergo-pharmacy-docs-${data.aws_caller_identity.current.account_id}"

  tags = {
    Name = "pharmacy-docs"
  }
}

# S3 Bucket para Backups
resource "aws_s3_bucket" "pharmacy_backups" {
  bucket = "abstergo-pharmacy-backups-${data.aws_caller_identity.current.account_id}"

  tags = {
    Name = "pharmacy-backups"
  }
}

# ============================================
# IAM ROLES E POLICIES
# ============================================

# IAM Role para EC2
resource "aws_iam_role" "ec2_role" {
  name = "pharmacy-ec2-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })
}

# Policy para acessar S3
resource "aws_iam_role_policy" "ec2_s3_policy" {
  name = "pharmacy-ec2-s3-policy"
  role = aws_iam_role.ec2_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]
        Resource = [
          "${aws_s3_bucket.pharmacy_images.arn}/*",
          "${aws_s3_bucket.pharmacy_docs.arn}/*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "s3:ListBucket"
        ]
        Resource = [
          aws_s3_bucket.pharmacy_images.arn,
          aws_s3_bucket.pharmacy_docs.arn
        ]
      }
    ]
  })
}

# Policy para CloudWatch
resource "aws_iam_role_policy_attachment" "ec2_cloudwatch_policy" {
  role       = aws_iam_role.ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}

# Instance Profile
resource "aws_iam_instance_profile" "ec2_profile" {
  name = "pharmacy-ec2-profile"
  role = aws_iam_role.ec2_role.name
}

# Data source para obter Account ID
data "aws_caller_identity" "current" {}

# ============================================
# OUTPUTS
# ============================================

output "alb_dns_name" {
  description = "DNS name do Application Load Balancer"
  value       = aws_lb.pharmacy_alb.dns_name
}

output "rds_endpoint" {
  description = "Endpoint do banco de dados RDS"
  value       = aws_db_instance.pharmacy_db.endpoint
  sensitive   = true
}

output "s3_images_bucket" {
  description = "Nome do bucket S3 para imagens"
  value       = aws_s3_bucket.pharmacy_images.id
}

output "s3_docs_bucket" {
  description = "Nome do bucket S3 para documentos"
  value       = aws_s3_bucket.pharmacy_docs.id
}

output "vpc_id" {
  description = "ID da VPC"
  value       = aws_vpc.pharmacy_vpc.id
}

output "asg_name" {
  description = "Nome do Auto Scaling Group"
  value       = aws_autoscaling_group.pharmacy_asg.name
}