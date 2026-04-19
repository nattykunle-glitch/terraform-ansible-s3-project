terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-2"
}

# ----------------------------
# DEFAULT VPC
# ----------------------------
data "aws_vpc" "default" {
  default = true
}

# ----------------------------
# SUBNET (PUBLIC)
# ----------------------------
resource "aws_subnet" "main" {
  vpc_id                  = data.aws_vpc.default.id
  cidr_block              = "172.31.100.0/24"
  availability_zone       = "us-east-2a"
  map_public_ip_on_launch = true

  tags = {
    Name = "main-subnet"
  }
}

# ----------------------------
# INTERNET GATEWAY
# ----------------------------
resource "aws_internet_gateway" "gw" {
  vpc_id = data.aws_vpc.default.id
}

# ----------------------------
# ROUTE TABLE
# ----------------------------
resource "aws_route_table" "rt" {
  vpc_id = data.aws_vpc.default.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.gw.id
  }
}

# ----------------------------
# ROUTE TABLE ASSOCIATION
# ----------------------------
resource "aws_route_table_association" "rta" {
  subnet_id      = aws_subnet.main.id
  route_table_id = aws_route_table.rt.id
}

# ----------------------------
# SECURITY GROUP
# ----------------------------
module "security_group" {
  source = "../../modules/security_group"
  vpc_id = data.aws_vpc.default.id
}

# ============================
# S3 BUCKET
# ============================
resource "aws_s3_bucket" "app_bucket" {
  bucket        = "tech3-ayokunle-ansible-001"
  force_destroy = true   # 🔥 IMPORTANT

  tags = {
    Name = "tech3-app-bucket"
  }
}

# ============================
# IAM ROLE FOR EC2
# ============================
resource "aws_iam_role" "ec2_role" {
  name = "ec2-s3-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

# ============================
# IAM POLICY (READ FROM S3)
# ============================
resource "aws_iam_policy" "s3_read_policy" {
  name = "s3-read-policy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = ["s3:GetObject"]
        Resource = "${aws_s3_bucket.app_bucket.arn}/*"
      },
      {
        Effect = "Allow"
        Action = ["s3:ListBucket"]
        Resource = aws_s3_bucket.app_bucket.arn
      }
    ]
  })
}

# ============================
# ATTACH POLICY TO ROLE
# ============================
resource "aws_iam_role_policy_attachment" "attach_s3" {
  role       = aws_iam_role.ec2_role.name
  policy_arn = aws_iam_policy.s3_read_policy.arn
}

# ============================
# INSTANCE PROFILE (CRITICAL)
# ============================
resource "aws_iam_instance_profile" "ec2_profile" {
  name = "ec2-profile"
  role = aws_iam_role.ec2_role.name
}

# ============================
# EC2 INSTANCE
# ============================
module "ec2" {
  source = "../../modules/ec2"

  ami               = "ami-0fb653ca2d3203ac1"
  instance_type     = "t3.micro"
  security_group_id = module.security_group.security_group_id
  subnet_id         = aws_subnet.main.id
  key_name          = "Ansible"

  iam_instance_profile = aws_iam_instance_profile.ec2_profile.name

  depends_on = [
    aws_iam_role_policy_attachment.attach_s3
  ]
}

# ============================
# OUTPUT
# ============================
output "ec2_public_ip" {
  value = module.ec2.public_ip
}