terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 4.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
  # Vulnerability: Hardcoded AWS credentials
  access_key = "AKIAIOSFODNN7EXAMPLE"
  secret_key = "wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY"
}

# Vulnerability: S3 bucket with public access
resource "aws_s3_bucket" "app_bucket" {
  bucket = "my-vulnerable-app-bucket"
  
  # Vulnerability: ACL allows public read
  acl = "public-read"
}

resource "aws_s3_bucket_public_access_block" "app_bucket" {
  bucket = aws_s3_bucket.app_bucket.id

  # Vulnerability: Public access not blocked
  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

# Vulnerability: S3 bucket without encryption
resource "aws_s3_bucket" "data_bucket" {
  bucket = "my-sensitive-data-bucket"
  # No encryption configured
}

# Vulnerability: Security group allowing access from anywhere
resource "aws_security_group" "vulnerable_sg" {
  name        = "vulnerable-app-sg"
  description = "Insecure security group"
  vpc_id      = aws_vpc.main.id

  # Vulnerability: SSH open to the world
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "SSH from anywhere"
  }

  # Vulnerability: RDP open to the world
  ingress {
    from_port   = 3389
    to_port     = 3389
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "RDP from anywhere"
  }

  # Vulnerability: Telnet open to the world
  ingress {
    from_port   = 23
    to_port     = 23
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Telnet from anywhere"
  }

  # Vulnerability: All ports open
  ingress {
    from_port   = 0
    to_port     = 65535
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "All TCP ports"
  }

  # Vulnerability: Unrestricted egress
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_vpc" "main" {
  cidr_block = "10.0.0.0/16"
  
  # Vulnerability: No flow logs enabled
  tags = {
    Name = "main-vpc"
  }
}

resource "aws_subnet" "public" {
  vpc_id     = aws_vpc.main.id
  cidr_block = "10.0.1.0/24"
  
  # Vulnerability: Auto-assign public IP
  map_public_ip_on_launch = true
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id
}

# Vulnerability: EC2 instance with multiple issues
resource "aws_instance" "app_server" {
  ami           = "ami-0c55b159cbfafe1f0"
  instance_type = "t2.micro"
  subnet_id     = aws_subnet.public.id
  
  vpc_security_group_ids = [aws_security_group.vulnerable_sg.id]
  
  # Vulnerability: IMDSv1 enabled (should use IMDSv2)
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "optional"
  }

  # Vulnerability: No monitoring enabled
  monitoring = false

  # Vulnerability: Secrets in user data
  user_data = <<-EOF
              #!/bin/bash
              # Hardcoded secrets in user data
              export DB_PASSWORD="SuperSecret123!"
              export API_KEY="sk-1234567890abcdefghijklmnop"
              export AWS_SECRET_KEY="wJalrXUtnFEMI/K7MDENG/bPxRfiCY"
              
              # Install Docker
              apt-get update
              apt-get install -y docker.io
              
              # Run vulnerable app
              docker run -d -p 3000:3000 vulnerable-app
              
              # More hardcoded credentials
              echo "admin:password123" > /root/.credentials
              mysql -u root -pRootPass123 < setup.sql
              EOF

  # Vulnerability: Unencrypted root block device
  root_block_device {
    encrypted = false
    volume_size = 20
  }

  tags = {
    Name = "VulnerableAppServer"
  }
}

# Vulnerability: RDS with multiple issues
resource "aws_db_instance" "database" {
  identifier           = "vulnerable-db"
  engine               = "mysql"
  engine_version       = "5.7"
  instance_class       = "db.t2.micro"
  allocated_storage    = 20
  
  # Vulnerability: Hardcoded database credentials
  username = "admin"
  password = "Password123!"
  
  # Vulnerability: Publicly accessible database
  publicly_accessible = true
  
  # Vulnerability: No encryption at rest
  storage_encrypted = false
  
  # Vulnerability: Backup retention too short
  backup_retention_period = 0
  
  # Vulnerability: Skip final snapshot
  skip_final_snapshot = true
  
  # Vulnerability: Auto minor version upgrade disabled
  auto_minor_version_upgrade = false
  
  # Vulnerability: Deletion protection disabled
  deletion_protection = false
  
  vpc_security_group_ids = [aws_security_group.vulnerable_sg.id]
}

# Vulnerability: IAM user with inline policy and access keys
resource "aws_iam_user" "app_user" {
  name = "vulnerable-app-user"
}

resource "aws_iam_access_key" "app_user_key" {
  user = aws_iam_user.app_user.name
}

# Vulnerability: Overly permissive IAM policy
resource "aws_iam_user_policy" "app_user_policy" {
  name = "app-user-policy"
  user = aws_iam_user.app_user.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = "*"
        Resource = "*"
      }
    ]
  })
}

# Vulnerability: CloudWatch logs not encrypted
resource "aws_cloudwatch_log_group" "app_logs" {
  name = "/aws/app/logs"
  
  # No KMS key specified
  retention_in_days = 7
}

# Vulnerability: EBS volume unencrypted
resource "aws_ebs_volume" "data" {
  availability_zone = "us-east-1a"
  size              = 10
  
  # Vulnerability: No encryption
  encrypted = false
}

# Vulnerability: Secrets in outputs
output "database_password" {
  value = "Password123!"
  description = "Database password"
}

output "api_secret_key" {
  value = "sk-1234567890abcdefghijklmnop"
  description = "API secret key"
}

output "aws_access_key" {
  value = aws_iam_access_key.app_user_key.id
  description = "IAM user access key"
}

output "aws_secret_key" {
  value = aws_iam_access_key.app_user_key.secret
  sensitive = false  # Vulnerability: Not marked sensitive
  description = "IAM user secret key"
}
