variable "name_prefix" {
  description = "Project prefix for resource naming."
  type        = string
}

variable "spoke_name" {
  description = "Friendly workload label shown by the sample web server."
  type        = string
}

variable "ami_id" {
  description = "Regional Amazon Linux 2023 AMI ID."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type."
  type        = string
}

variable "subnet_id" {
  description = "Private application subnet ID."
  type        = string
}

variable "security_group_id" {
  description = "Security group ID attached to this instance."
  type        = string
}

variable "instance_profile_name" {
  description = "IAM instance profile used for Systems Manager access."
  type        = string
}
