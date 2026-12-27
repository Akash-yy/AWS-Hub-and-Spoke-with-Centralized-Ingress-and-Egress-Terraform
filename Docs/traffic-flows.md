# Routing and traffic flows

## Inbound: Internet -> ALB -> EC2 in a Spoke

1. Client traffic reaches the Hub Internet Gateway.
2. The public Application Load Balancer accepts HTTP on TCP/80.
3. The ALB target group uses `target_type = "ip"` and registers the private IP of an EC2 instance in a Spoke VPC.
4. The Hub public-subnet route table has explicit routes for each Spoke CIDR pointing to the Transit Gateway.
5. The TGW route table has propagated Spoke VPC CIDRs, so traffic is routed to the correct Spoke attachment.
6. The Spoke VPC local route delivers traffic to the private EC2 subnet.
7. The EC2 security group permits TCP/80 only from the Hub ALB subnet CIDRs.

The response travels from the EC2 instance to the TGW using the Spoke private route table's default route. The TGW has the Hub VPC CIDR as a propagated route and returns the packet to the Hub attachment. The Hub attachment subnet route table's local VPC route delivers the response to the ALB.

## Outbound: EC2 in a Spoke -> Internet

1. The EC2 instance sends internet-bound traffic to the Transit Gateway using its private subnet route table (`0.0.0.0/0 -> TGW`).
2. The TGW has a static default route (`0.0.0.0/0 -> Hub VPC attachment`).
3. The packet enters the Hub VPC through a TGW attachment subnet. That subnet's route table sends `0.0.0.0/0` to the centralized NAT Gateway.
4. The NAT Gateway performs source NAT. Its public subnet route table sends internet traffic to the Internet Gateway.
5. Return traffic reaches the NAT Gateway, is reverse-translated, and is routed from the Hub public subnet to the appropriate Spoke CIDR through the TGW.
6. The TGW's propagated Spoke route returns the packet to the correct VPC attachment and EC2 instance.

## TGW route-table behaviour

This lab intentionally uses one custom TGW route table. Hub and Spoke attachments are explicitly associated with it, and all three VPC CIDRs are propagated into it. A static `0.0.0.0/0` route points to the Hub attachment.

More-specific propagated VPC routes take precedence over the default route. Consequently, Spoke-to-Spoke traffic is routed directly by the TGW in this basic design. Security groups still control which application ports are reachable. A production design that requires hard Spoke isolation should use separate TGW route tables and explicit segmentation/inspection controls.

## Lab simplifications

- One NAT Gateway is used to reduce hourly cost. It is a single-AZ egress design and can incur cross-AZ data charges for traffic from the second Hub AZ. A production design normally deploys a NAT Gateway in each AZ and uses AZ-local routes.
- Each Spoke has one application subnet and one EC2 instance in the first AZ. The Hub ALB has subnets in two AZs because an internet-facing ALB requires at least two enabled AZ subnets.
- This lab uses HTTP on port 80. It does not configure TLS, AWS WAF, Auto Scaling, VPC Flow Logs, VPC endpoints, or a production-grade multi-AZ application tier.
