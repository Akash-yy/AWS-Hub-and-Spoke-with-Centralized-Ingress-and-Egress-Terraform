# ------------------------------------------------------------------------------
# HUB VPC
# ------------------------------------------------------------------------------
resource "aws_vpc" "hub" {
  cidr_block           = var.hub_vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "${var.project_name}-hub-vpc" }
}

resource "aws_internet_gateway" "hub" {
  vpc_id = aws_vpc.hub.id
  tags   = { Name = "${var.project_name}-hub-igw" }
}

resource "aws_subnet" "hub_public" {
  for_each = local.hub_public_subnets

  vpc_id                  = aws_vpc.hub.id
  availability_zone       = each.value.az
  cidr_block              = each.value.cidr
  map_public_ip_on_launch = true

  tags = { Name = "${var.project_name}-hub-public-${each.key}" }
}

resource "aws_subnet" "hub_tgw" {
  for_each = local.hub_tgw_subnets

  vpc_id            = aws_vpc.hub.id
  availability_zone = each.value.az
  cidr_block        = each.value.cidr

  tags = { Name = "${var.project_name}-hub-tgw-${each.key}" }
}

resource "aws_route_table" "hub_public" {
  vpc_id = aws_vpc.hub.id
  tags   = { Name = "${var.project_name}-hub-public-rt" }
}

resource "aws_route" "hub_public_default_to_igw" {
  route_table_id         = aws_route_table.hub_public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.hub.id
}

resource "aws_route_table_association" "hub_public" {
  for_each = aws_subnet.hub_public

  subnet_id      = each.value.id
  route_table_id = aws_route_table.hub_public.id
}

# One NAT Gateway keeps the lab cheaper than a production design with one NAT per AZ.
resource "aws_eip" "hub_nat" {
  domain = "vpc"
  tags   = { Name = "${var.project_name}-hub-nat-eip" }
}

resource "aws_nat_gateway" "hub" {
  allocation_id = aws_eip.hub_nat.id
  subnet_id     = aws_subnet.hub_public["az1"].id

  depends_on = [
    aws_internet_gateway.hub,
    aws_route.hub_public_default_to_igw,
    aws_route_table_association.hub_public
  ]

  tags = { Name = "${var.project_name}-hub-nat" }
}

resource "aws_route_table" "hub_tgw" {
  vpc_id = aws_vpc.hub.id
  tags   = { Name = "${var.project_name}-hub-tgw-rt" }
}

# Traffic arriving from Spokes through the Hub TGW attachment uses this default route
# to reach the centralized NAT Gateway.
resource "aws_route" "hub_tgw_default_to_nat" {
  route_table_id         = aws_route_table.hub_tgw.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.hub.id
}

resource "aws_route_table_association" "hub_tgw" {
  for_each = aws_subnet.hub_tgw

  subnet_id      = each.value.id
  route_table_id = aws_route_table.hub_tgw.id
}

# ------------------------------------------------------------------------------
# SPOKE 1 VPC
# ------------------------------------------------------------------------------
resource "aws_vpc" "spoke1" {
  cidr_block           = var.spoke1_vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "${var.project_name}-spoke1-vpc" }
}

resource "aws_subnet" "spoke1_app" {
  vpc_id                  = aws_vpc.spoke1.id
  availability_zone       = local.azs[0]
  cidr_block              = "10.1.1.0/24"
  map_public_ip_on_launch = false

  tags = { Name = "${var.project_name}-spoke1-private-app" }
}

resource "aws_subnet" "spoke1_tgw" {
  vpc_id            = aws_vpc.spoke1.id
  availability_zone = local.azs[0]
  cidr_block        = "10.1.11.0/24"

  tags = { Name = "${var.project_name}-spoke1-tgw" }
}

resource "aws_route_table" "spoke1_private" {
  vpc_id = aws_vpc.spoke1.id
  tags   = { Name = "${var.project_name}-spoke1-private-rt" }
}

resource "aws_route_table_association" "spoke1_app" {
  subnet_id      = aws_subnet.spoke1_app.id
  route_table_id = aws_route_table.spoke1_private.id
}

resource "aws_route_table_association" "spoke1_tgw" {
  subnet_id      = aws_subnet.spoke1_tgw.id
  route_table_id = aws_route_table.spoke1_private.id
}

# ------------------------------------------------------------------------------
# SPOKE 2 VPC
# ------------------------------------------------------------------------------
resource "aws_vpc" "spoke2" {
  cidr_block           = var.spoke2_vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "${var.project_name}-spoke2-vpc" }
}

resource "aws_subnet" "spoke2_app" {
  vpc_id                  = aws_vpc.spoke2.id
  availability_zone       = local.azs[0]
  cidr_block              = "10.2.1.0/24"
  map_public_ip_on_launch = false

  tags = { Name = "${var.project_name}-spoke2-private-app" }
}

resource "aws_subnet" "spoke2_tgw" {
  vpc_id            = aws_vpc.spoke2.id
  availability_zone = local.azs[0]
  cidr_block        = "10.2.11.0/24"

  tags = { Name = "${var.project_name}-spoke2-tgw" }
}

resource "aws_route_table" "spoke2_private" {
  vpc_id = aws_vpc.spoke2.id
  tags   = { Name = "${var.project_name}-spoke2-private-rt" }
}

resource "aws_route_table_association" "spoke2_app" {
  subnet_id      = aws_subnet.spoke2_app.id
  route_table_id = aws_route_table.spoke2_private.id
}

resource "aws_route_table_association" "spoke2_tgw" {
  subnet_id      = aws_subnet.spoke2_tgw.id
  route_table_id = aws_route_table.spoke2_private.id
}
