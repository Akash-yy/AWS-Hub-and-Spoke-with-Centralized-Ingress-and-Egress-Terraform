# The ALB accepts demo HTTP traffic. Restrict alb_ingress_cidr to your public IP/32 for testing.
resource "aws_security_group" "alb" {
  name        = "${var.project_name}-alb-sg"
  description = "Allow HTTP from the configured client CIDR and forward to Spoke workloads."
  vpc_id      = aws_vpc.hub.id

  ingress {
    description = "Demo HTTP ingress"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = [var.alb_ingress_cidr]
  }

  egress {
    description = "HTTP to private Spoke workloads"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = [var.spoke1_vpc_cidr, var.spoke2_vpc_cidr]
  }

  tags = { Name = "${var.project_name}-alb-sg" }
}

resource "aws_security_group" "spoke1_web" {
  name        = "${var.project_name}-spoke1-web-sg"
  description = "Allow HTTP only from the Hub ALB subnets."
  vpc_id      = aws_vpc.spoke1.id

  ingress {
    description = "HTTP from Hub ALB subnets"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = local.hub_public_subnet_cidrs
  }

  egress {
    description = "Outbound via centralized Hub NAT for package and SSM access"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project_name}-spoke1-web-sg" }
}

resource "aws_security_group" "spoke2_web" {
  name        = "${var.project_name}-spoke2-web-sg"
  description = "Allow HTTP only from the Hub ALB subnets."
  vpc_id      = aws_vpc.spoke2.id

  ingress {
    description = "HTTP from Hub ALB subnets"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = local.hub_public_subnet_cidrs
  }

  egress {
    description = "Outbound via centralized Hub NAT for package and SSM access"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project_name}-spoke2-web-sg" }
}

# EC2 instances are managed through Systems Manager Session Manager; no SSH key or public IP is used.
resource "aws_iam_role" "ec2_ssm" {
  name = "${var.project_name}-ec2-ssm-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = "sts:AssumeRole"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = { Name = "${var.project_name}-ec2-ssm-role" }
}

resource "aws_iam_role_policy_attachment" "ssm_core" {
  role       = aws_iam_role.ec2_ssm.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "ec2_ssm" {
  name = "${var.project_name}-ec2-ssm-profile"
  role = aws_iam_role.ec2_ssm.name
}
