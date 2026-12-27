# The same child module is called twice with different subnet and security-group inputs.
# This demonstrates module reuse without hiding the network-routing resources in the root module.
module "spoke1_web" {
  source = "./modules/web-instance"

  name_prefix           = var.project_name
  spoke_name            = "Spoke 1"
  ami_id                = data.aws_ssm_parameter.al2023_ami.value
  instance_type         = var.instance_type
  subnet_id             = aws_subnet.spoke1_app.id
  security_group_id     = aws_security_group.spoke1_web.id
  instance_profile_name = aws_iam_instance_profile.ec2_ssm.name

  # Wait for the centralized egress path before bootstrapping packages and the SSM agent.
  depends_on = [
    aws_route.spoke1_default_to_tgw,
    aws_route_table_association.spoke1_app,
    aws_route_table_association.spoke1_tgw,
    aws_ec2_transit_gateway_vpc_attachment.spoke1,
    aws_ec2_transit_gateway_route_table_association.spoke1,
    aws_ec2_transit_gateway_route_table_propagation.spoke1,
    aws_ec2_transit_gateway_route_table_association.hub,
    aws_ec2_transit_gateway_route_table_propagation.hub,
    aws_ec2_transit_gateway_route.default_to_hub,
    aws_route_table_association.hub_tgw,
    aws_route.hub_tgw_default_to_nat,
    aws_route.hub_public_default_to_igw
  ]
}

module "spoke2_web" {
  source = "./modules/web-instance"

  name_prefix           = var.project_name
  spoke_name            = "Spoke 2"
  ami_id                = data.aws_ssm_parameter.al2023_ami.value
  instance_type         = var.instance_type
  subnet_id             = aws_subnet.spoke2_app.id
  security_group_id     = aws_security_group.spoke2_web.id
  instance_profile_name = aws_iam_instance_profile.ec2_ssm.name

  depends_on = [
    aws_route.spoke2_default_to_tgw,
    aws_route_table_association.spoke2_app,
    aws_route_table_association.spoke2_tgw,
    aws_ec2_transit_gateway_vpc_attachment.spoke2,
    aws_ec2_transit_gateway_route_table_association.spoke2,
    aws_ec2_transit_gateway_route_table_propagation.spoke2,
    aws_ec2_transit_gateway_route_table_association.hub,
    aws_ec2_transit_gateway_route_table_propagation.hub,
    aws_ec2_transit_gateway_route.default_to_hub,
    aws_route_table_association.hub_tgw,
    aws_route.hub_tgw_default_to_nat,
    aws_route.hub_public_default_to_igw
  ]
}
