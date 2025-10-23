variable "region" {
  default = "ap-southeast-1"
}

variable "vpc_id" {
  description = "Your existing VPC ID"
  default     = "vpc-0d3360c0d0d44198b"
}

variable "subnet_id" {
  description = "Your subnet ID"
  default     = "subnet-0ef3c8767c2cc76a4"
}

variable "ami_id" {
  description = "Ubuntu 22.04 AMI ID "
  default     = "ami-0a2fc2446ff3412c3"
}

variable "public_key_path" {
  description = "SSH public key"
  default     = "k8s-key.pem"
}
