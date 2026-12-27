data "aws_availability_zones" "available" {
  state = "available"
}

# Amazon Linux 2023 publishes the current regional AMI ID in this public SSM parameter.
data "aws_ssm_parameter" "al2023_ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}
