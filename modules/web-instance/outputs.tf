output "instance_id" {
  description = "ID of the provisioned EC2 instance."
  value       = aws_instance.this.id
}

output "private_ip" {
  description = "Private IPv4 address registered in the central ALB target group."
  value       = aws_instance.this.private_ip
}
