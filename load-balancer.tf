resource "aws_lb" "hub" {
  name               = substr("${var.project_name}-alb", 0, 32)
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = [for subnet in values(aws_subnet.hub_public) : subnet.id]

  enable_deletion_protection = false

  # Ensure the route tables and TGW attachments exist before target health checks begin.
  depends_on = [
    aws_route_table_association.hub_public,
    aws_route.hub_public_to_spoke1,
    aws_route.hub_public_to_spoke2,
    aws_ec2_transit_gateway_route_table_propagation.spoke1,
    aws_ec2_transit_gateway_route_table_propagation.spoke2
  ]

  tags = { Name = "${var.project_name}-central-alb" }
}

# Cross-VPC targets are registered by private IP, not by EC2 instance ID.
# The Hub public-subnet route table sends Spoke CIDRs to the Transit Gateway.
resource "aws_lb_target_group" "spoke1" {
  name        = substr("${var.project_name}-spoke1-tg", 0, 32)
  port        = 8080
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = aws_vpc.hub.id

  health_check {
    enabled             = true
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }

  tags = { Name = "${var.project_name}-spoke1-targets" }
}

resource "aws_lb_target_group" "spoke2" {
  name        = substr("${var.project_name}-spoke2-tg", 0, 32)
  port        = 8080
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = aws_vpc.hub.id

  health_check {
    enabled             = true
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }

  tags = { Name = "${var.project_name}-spoke2-targets" }
}

resource "aws_lb_target_group_attachment" "spoke1" {
  target_group_arn = aws_lb_target_group.spoke1.arn
  target_id        = module.spoke1_web.private_ip
  port             = 8080
}

resource "aws_lb_target_group_attachment" "spoke2" {
  target_group_arn = aws_lb_target_group.spoke2.arn
  target_id        = module.spoke2_web.private_ip
  port             = 8080
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.hub.arn
  port              = 8080
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.spoke1.arn
  }
}

# Example path-based routing: /spoke2/ is sent to the second Spoke.
resource "aws_lb_listener_rule" "spoke2_path" {
  listener_arn = aws_lb_listener.http.arn
  priority     = 20

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.spoke2.arn
  }

  condition {
    path_pattern {
      values = ["/spoke2/*"]
    }
  }
}
