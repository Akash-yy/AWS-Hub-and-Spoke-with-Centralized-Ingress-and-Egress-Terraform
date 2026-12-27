output "alb_dns_name" {
  description = "Public DNS name of the centralized Application Load Balancer."
  value       = aws_lb.hub.dns_name
}

output "spoke1_instance_private_ip" {
  description = "Private IP address of the Spoke 1 web EC2 instance."
  value       = module.spoke1_web.private_ip
}

output "spoke2_instance_private_ip" {
  description = "Private IP address of the Spoke 2 web EC2 instance."
  value       = module.spoke2_web.private_ip
}

output "transit_gateway_id" {
  description = "ID of the central AWS Transit Gateway."
  value       = aws_ec2_transit_gateway.main.id
}

output "hub_vpc_id" {
  value = aws_vpc.hub.id
}

output "spoke1_vpc_id" {
  value = aws_vpc.spoke1.id
}

output "spoke2_vpc_id" {
  value = aws_vpc.spoke2.id
}
