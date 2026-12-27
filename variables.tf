variable "aws_region" {
  description = "AWS region for the lab."
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "Short prefix used in resource names."
  type        = string
  default     = "hub-spoke-lab"

  validation {
    condition     = can(regex("^[a-zA-Z0-9-]+$", var.project_name)) && length(var.project_name) <= 20
    error_message = "project_name must be <= 20 characters and contain only letters, numbers, and hyphens."
  }
}

variable "hub_vpc_cidr" {
  description = "CIDR block for the central Hub VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "spoke1_vpc_cidr" {
  description = "CIDR block for Spoke 1. Must not overlap any other VPC."
  type        = string
  default     = "10.1.0.0/16"
}

variable "spoke2_vpc_cidr" {
  description = "CIDR block for Spoke 2. Must not overlap any other VPC."
  type        = string
  default     = "10.2.0.0/16"
}

variable "instance_type" {
  description = "EC2 instance type used by the two private web servers."
  type        = string
  default     = "t3.micro"
}

variable "alb_ingress_cidr" {
  description = "CIDR allowed to access the demo ALB over HTTP. Restrict this to your public IP/32 when possible."
  type        = string
  default     = "0.0.0.0/0"
}
