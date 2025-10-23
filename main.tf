terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  required_version = ">= 1.6.0"
}

provider "aws" {
  region = var.region
}

# --- Key Pair ---
resource "tls_private_key" "k8s_key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}
resource "aws_key_pair" "k8s_key" {
  key_name   = "k8s-new"
  public_key = tls_private_key.k8s_key.public_key_openssh
}
resource "local_file" "private_key" {
  content         = tls_private_key.k8s_key.private_key_pem
  filename        = var.public_key_path
  file_permission = "0600"
}

# --- Security Group ---
resource "aws_security_group" "k8s_sg" {
  name        = "k8s-cluster-new"
  description = "Allow Kubernetes and SSH traffic"
  vpc_id      = var.vpc_id

  dynamic "ingress" {
    for_each = [22, 6443, 2379, 2380, 10250, 10251, 10252, 30000]
    content {
      from_port   = ingress.value
      to_port     = ingress.value
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# --- Master Node ---
resource "aws_instance" "master" {
  ami                    = var.ami_id
  instance_type          = "t3.medium"
  key_name               = aws_key_pair.k8s_key.key_name
  subnet_id              = var.subnet_id
  vpc_security_group_ids = [aws_security_group.k8s_sg.id]
  user_data              = file("${path.module}/user_data_master.sh")

  tags = {
    Name = "control-plane"
  }
}

# --- Worker Nodes ---
resource "aws_instance" "worker" {
  count                  = 2
  ami                    = var.ami_id
  instance_type          = "t3.small"
  key_name               = aws_key_pair.k8s_key.key_name
  subnet_id              = var.subnet_id
  vpc_security_group_ids = [aws_security_group.k8s_sg.id]
  user_data              = file("${path.module}/user_data.worker.sh")

  tags = {
    Name = "worker-${count.index + 1}"
  }
}

# --- Outputs ---
output "master_public_ip" {
  value = aws_instance.master.public_ip
}

output "worker_public_ips" {
  value = [for w in aws_instance.worker : w.public_ip]
}
