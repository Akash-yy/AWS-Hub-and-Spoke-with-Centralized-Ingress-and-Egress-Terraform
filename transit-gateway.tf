resource "aws_ec2_transit_gateway" "main" {
  description                     = "Transit Gateway for ${var.project_name}"
  amazon_side_asn                 = 64512
  dns_support                     = "enable"
  vpn_ecmp_support                = "enable"
  auto_accept_shared_attachments  = "disable"
  default_route_table_association = "disable"
  default_route_table_propagation = "disable"

  tags = { Name = "${var.project_name}-tgw" }
}

resource "aws_ec2_transit_gateway_vpc_attachment" "hub" {
  subnet_ids         = [for subnet in values(aws_subnet.hub_tgw) : subnet.id]
  transit_gateway_id = aws_ec2_transit_gateway.main.id
  vpc_id             = aws_vpc.hub.id

  dns_support                                      = "enable"
  ipv6_support                                     = "disable"
  appliance_mode_support                           = "disable"
  transit_gateway_default_route_table_association = false
  transit_gateway_default_route_table_propagation = false

  tags = { Name = "${var.project_name}-hub-attachment" }
}

resource "aws_ec2_transit_gateway_vpc_attachment" "spoke1" {
  subnet_ids         = [aws_subnet.spoke1_tgw.id]
  transit_gateway_id = aws_ec2_transit_gateway.main.id
  vpc_id             = aws_vpc.spoke1.id

  dns_support                                      = "enable"
  ipv6_support                                     = "disable"
  appliance_mode_support                           = "disable"
  transit_gateway_default_route_table_association = false
  transit_gateway_default_route_table_propagation = false

  tags = { Name = "${var.project_name}-spoke1-attachment" }
}

resource "aws_ec2_transit_gateway_vpc_attachment" "spoke2" {
  subnet_ids         = [aws_subnet.spoke2_tgw.id]
  transit_gateway_id = aws_ec2_transit_gateway.main.id
  vpc_id             = aws_vpc.spoke2.id

  dns_support                                      = "enable"
  ipv6_support                                     = "disable"
  appliance_mode_support                           = "disable"
  transit_gateway_default_route_table_association = false
  transit_gateway_default_route_table_propagation = false

  tags = { Name = "${var.project_name}-spoke2-attachment" }
}

resource "aws_ec2_transit_gateway_route_table" "main" {
  transit_gateway_id = aws_ec2_transit_gateway.main.id
  tags               = { Name = "${var.project_name}-tgw-rt" }
}

# Explicitly associate all three attachments with the custom TGW route table.
resource "aws_ec2_transit_gateway_route_table_association" "hub" {
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.hub.id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.main.id
}

resource "aws_ec2_transit_gateway_route_table_association" "spoke1" {
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.spoke1.id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.main.id
}

resource "aws_ec2_transit_gateway_route_table_association" "spoke2" {
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.spoke2.id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.main.id
}

# Propagation installs the Hub and Spoke VPC CIDRs in the TGW route table.
resource "aws_ec2_transit_gateway_route_table_propagation" "hub" {
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.hub.id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.main.id
}

resource "aws_ec2_transit_gateway_route_table_propagation" "spoke1" {
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.spoke1.id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.main.id
}

resource "aws_ec2_transit_gateway_route_table_propagation" "spoke2" {
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.spoke2.id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.main.id
}

# The default route sends internet-bound traffic from either Spoke to the Hub attachment.
# More-specific propagated VPC CIDRs take precedence for traffic destined to another VPC.
resource "aws_ec2_transit_gateway_route" "default_to_hub" {
  destination_cidr_block         = "0.0.0.0/0"
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.hub.id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.main.id

  depends_on = [
    aws_ec2_transit_gateway_route_table_association.hub,
    aws_ec2_transit_gateway_route_table_association.spoke1,
    aws_ec2_transit_gateway_route_table_association.spoke2,
    aws_ec2_transit_gateway_route_table_propagation.hub,
    aws_ec2_transit_gateway_route_table_propagation.spoke1,
    aws_ec2_transit_gateway_route_table_propagation.spoke2
  ]
}

# VPC subnet routes: public Hub subnets send private Spoke CIDRs to TGW.
resource "aws_route" "hub_public_to_spoke1" {
  route_table_id         = aws_route_table.hub_public.id
  destination_cidr_block = var.spoke1_vpc_cidr
  transit_gateway_id     = aws_ec2_transit_gateway.main.id
}

resource "aws_route" "hub_public_to_spoke2" {
  route_table_id         = aws_route_table.hub_public.id
  destination_cidr_block = var.spoke2_vpc_cidr
  transit_gateway_id     = aws_ec2_transit_gateway.main.id
}

# Spoke private route tables send non-local traffic to the Transit Gateway.
resource "aws_route" "spoke1_default_to_tgw" {
  route_table_id         = aws_route_table.spoke1_private.id
  destination_cidr_block = "0.0.0.0/0"
  transit_gateway_id     = aws_ec2_transit_gateway.main.id
}

resource "aws_route" "spoke2_default_to_tgw" {
  route_table_id         = aws_route_table.spoke2_private.id
  destination_cidr_block = "0.0.0.0/0"
  transit_gateway_id     = aws_ec2_transit_gateway.main.id
}
