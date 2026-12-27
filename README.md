# AWS Hub-and-Spoke with Centralized Ingress and Egress (Terraform)

A deliberately focused Terraform lab that creates:

- **Hub VPC**: Internet Gateway, one public NAT Gateway, public ALB subnets, and dedicated TGW attachment subnets.
- **Spoke 1 VPC**: private EC2 web server and a TGW attachment subnet.
- **Spoke 2 VPC**: private EC2 web server and a TGW attachment subnet.
- **Transit Gateway**: explicit VPC attachments, one custom TGW route table, route associations, route propagation, and a default route to the Hub.
- **Terraform module**: one reusable `modules/web-instance` child module is called once for each Spoke.
- **Centralized ingress**: public ALB in the Hub forwards to private EC2 targets in the Spokes by private IP.
- **Centralized egress**: Spoke internet-bound traffic uses the TGW, Hub NAT Gateway, and Hub Internet Gateway.

This is a learning implementation, not a production reference architecture. Read `docs/traffic-flows.md` before applying it.

## Architecture

```mermaid
flowchart TB
    Internet((Internet)) --> IGW[Hub Internet Gateway]
    IGW --> ALB[Public ALB in Hub]
    IGW --> NAT[Hub NAT Gateway]
    ALB --> TGW[Transit Gateway]
    TGW --> S1[Spoke 1 VPC]
    TGW --> S2[Spoke 2 VPC]
    S1 --> EC2A[Private EC2 - Spoke 1]
    S2 --> EC2B[Private EC2 - Spoke 2]
    S1 -. outbound default route .-> TGW
    S2 -. outbound default route .-> TGW
    TGW -. default route to Hub .-> NAT
```

## Prerequisites

- Terraform CLI 1.10 or later.
- AWS CLI configured with credentials for a sandbox AWS account.
- IAM permissions to create VPCs, subnets, route tables, Internet/NAT gateways, Elastic IPs, Transit Gateway attachments and routes, security groups, IAM roles/profiles, EC2 instances, and an Application Load Balancer.
- Two available Availability Zones in the chosen region.

The default region is `ap-south-1`. Change it in `terraform.tfvars` if needed.

## Deploy

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` and replace `YOUR_PUBLIC_IP/32` with your public IP in CIDR notation. You can use `0.0.0.0/0` for a short-lived test, but that exposes the demo HTTP listener to the internet.

```bash
terraform init
terraform fmt -recursive
terraform validate
terraform plan -out=tfplan
```

Review the plan carefully. It creates billable AWS resources. Apply only when you are ready:

```bash
terraform apply tfplan
```

The first deployment can take several minutes because the NAT Gateway, Transit Gateway attachments, EC2 user data, and ALB target health checks need to become ready.

## Test

After apply, Terraform prints `alb_dns_name`.

```bash
# Default listener forwards to Spoke 1
curl -i http://$(terraform output -raw alb_dns_name)/

# Path rule forwards to Spoke 2
curl -i http://$(terraform output -raw alb_dns_name)/spoke2/
```

Expected response bodies contain `Hello from Spoke 1` and `Hello from Spoke 2`, respectively. If a target is initially unhealthy, wait for the instance user-data script and ALB health checks to finish, then retry.

The EC2 instances have no public IP and no SSH ingress. They receive the `AmazonSSMManagedInstanceCore` managed policy and can be accessed through Systems Manager Session Manager after the SSM agent registers successfully. The SSM agent and package bootstrap use outbound access through the centralized NAT Gateway.

## Destroy immediately after the lab

```bash
terraform destroy
```

Do not leave this running just to keep it available. NAT Gateway, Transit Gateway and attachments, ALB, EC2, EBS, Elastic IP, and data processing can incur charges. AWS Free Tier/credits do not necessarily cover all of these charges. Check the current pricing for your account/region before applying.

## Cost-conscious design choices

- One NAT Gateway instead of one NAT per AZ.
- One small EC2 instance per Spoke (`t3.micro` by default).
- No Network Firewall, GWLB, WAF, VPN, Direct Connect, or managed Kubernetes cluster.
- No public IPv4 address on either EC2 instance.

The single NAT Gateway is a lab cost compromise, not an HA recommendation. A production design should generally use a NAT Gateway per AZ and route each AZ through its local NAT Gateway.

## Important limitations / interview discussion points

1. **Single NAT Gateway**: creates an egress single point of failure and may cause cross-AZ charges.
2. **One EC2 per Spoke**: no Auto Scaling or application-level high availability.
3. **HTTP only**: use HTTPS with an ACM certificate and a restricted ingress CIDR for a real service.
4. **One TGW route table**: Spoke CIDRs are propagated to the same table, so Spoke-to-Spoke routing is possible. Security groups provide workload-level restrictions. Use separate TGW route tables/blackhole routes or inspection architecture if the business requires strict isolation.
5. **IP-type ALB targets**: the ALB registers private IP addresses, not remote EC2 instance IDs. This is appropriate for centralized ingress across VPCs, but it means target registration/lifecycle needs attention if the workloads later become dynamic. AWS has a reference architecture for centralized ALB ingress to EC2 targets across TGW using IP targets.
6. **Explicit network resources**: VPC and routing resources remain visible in the root module so the route dependencies are easy to inspect. The EC2 configuration is a reusable child module at `modules/web-instance`, called once per Spoke.
7. **Local Terraform state by default**: this keeps the lab easy to bootstrap. `backend.s3.tf.example` shows optional S3 remote state with native S3 lockfile support. Create the bucket first, copy the example to `backend.tf`, then run `terraform init -migrate-state`.

## Optional S3 remote state

Create an S3 bucket first, with versioning enabled, server-side encryption, public access blocked, and a tightly scoped bucket policy. Then:

```bash
cp backend.s3.tf.example backend.tf
# Edit backend.tf and set your bucket name and region.
terraform init -migrate-state
```

Terraform's S3 backend supports native state locking with `use_lockfile = true`. Do not commit `backend.tf`, `terraform.tfvars`, credentials, or state files to Git.

## Official references

- [AWS: Centralized Ingress with Application Load Balancer – Amazon EC2 Target](https://d1.awsstatic.com/architecture-diagrams/ArchitectureDiagrams/centralized-ingress-with-alb-and-ec2-target-ra.pdf)
- [AWS: How Transit Gateway works](https://docs.aws.amazon.com/vpc/latest/tgw/how-transit-gateways-work.html)
- [AWS: VPC attachments and route table requirements](https://docs.aws.amazon.com/vpc/latest/tgw/tgw-vpc-attachments.html)
- [AWS: Target groups for Application Load Balancers](https://docs.aws.amazon.com/elasticloadbalancing/latest/application/load-balancer-target-groups.html)
- [Terraform AWS provider: Transit Gateway route table association](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_transit_gateway_route_table_association)
- [Terraform AWS provider: ALB target group attachment](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb_target_group_attachment)
- [AWS IA: Hub-and-Spoke Terraform module (more advanced reference)](https://github.com/aws-ia/terraform-aws-network-hubandspoke)

## Validation status

This repository has been reviewed for resource relationships and route intent, but Terraform CLI is not installed in the authoring environment. Therefore `terraform init`, `terraform fmt`, `terraform validate`, and a live AWS deployment have **not** been executed here. Run the commands in the Deploy section in your own sandbox and inspect the plan before applying.
