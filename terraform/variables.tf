variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "Prefix used to name/tag all resources"
  type        = string
  default     = "portfolio"
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.11.0/24", "10.0.12.0/24"]
}

variable "availability_zones" {
  type    = list(string)
  default = ["ap-south-1a", "ap-south-1b"]
}

variable "instance_type" {
  description = "Instance type for both Jenkins and app servers"
  type        = string
  default     = "t3.micro"
}

# Amazon Linux 2023 AMI - update per region if you change aws_region
variable "ami_id" {
  description = "AMI ID for EC2 instances (Amazon Linux 2023)"
  type        = string
  default     = "ami-0f58b397bc5c1f2e8" # ap-south-1, verify/update before apply
}

variable "key_pair_name" {
  description = "Existing EC2 key pair name for SSH access to the Jenkins/public instance"
  type        = string
}

variable "my_ip" {
  description = "Your home/office IP in CIDR form, e.g. 49.36.xx.xx/32 - used to restrict SSH & Jenkins UI access"
  type        = string
}

variable "domain_name" {
  description = "Your root domain, e.g. example.com (must already be a registered domain)"
  type        = string
}

variable "subdomain" {
  description = "Subdomain to point at the app, e.g. www -> www.example.com. Use \"\" for root domain."
  type        = string
  default     = "www"
}

variable "create_hosted_zone" {
  description = "Set true if Route53 hosted zone does NOT already exist for domain_name. If your domain is registered elsewhere, set true, then update your registrar's nameservers with the output."
  type        = bool
  default     = false
}

variable "github_repo_url" {
  description = "HTTPS clone URL of your portfolio app repo, e.g. https://github.com/you/portfolio-app.git"
  type        = string
}

variable "app_port" {
  description = "Port your Node.js app listens on internally (nginx reverse-proxies 80 -> this)"
  type        = number
  default     = 3000
}

variable "asg_min_size" {
  type    = number
  default = 2
}

variable "asg_max_size" {
  type    = number
  default = 4
}

variable "asg_desired_capacity" {
  type    = number
  default = 2
}
