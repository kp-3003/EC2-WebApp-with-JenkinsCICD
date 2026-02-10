variable "aws_region" {
  description = "AWS region to deploy resources"
  type        = string
  default     = "us-east-1"
}

variable "instance_type" {
  description = "EC2 instance type (t2.micro for free tier)"
  type        = string
  default     = "t2.micro"
}

variable "key_name" {
  description = "Name of the SSH key pair to create and use for EC2 instances"
  type        = string
  default     = "project1-key"
}

variable "public_key_path" {
  description = "Path to the public SSH key file"
  type        = string
  default     = "~/.ssh/id_rsa.pub"
}

variable "allowed_ssh_cidr" {
  description = "CIDR block allowed to SSH into Jenkins server"
  type        = string
  default     = "0.0.0.0/0"
}

variable "project_name" {
  description = "Project name used for resource tagging"
  type        = string
  default     = "project1-ec2-jenkins"
}
