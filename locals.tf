locals {
  # The Hub spans two AZs because the internet-facing ALB requires subnets in at least two AZs.
  # For this cost-conscious lab, each Spoke has one workload subnet and one TGW attachment subnet in AZ 1.
  azs = slice(data.aws_availability_zones.available.names, 0, 2)

  hub_public_subnets = {
    az1 = { az = local.azs[0], cidr = "10.0.1.0/24" }
    az2 = { az = local.azs[1], cidr = "10.0.2.0/24" }
  }

  hub_tgw_subnets = {
    az1 = { az = local.azs[0], cidr = "10.0.11.0/24" }
    az2 = { az = local.azs[1], cidr = "10.0.12.0/24" }
  }

  hub_public_subnet_cidrs = [for subnet in values(local.hub_public_subnets) : subnet.cidr]
}
