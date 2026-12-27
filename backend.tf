# Optional: configure this only after creating the S3 bucket.
# Rename this file to backend.tf, replace the bucket name, then run:
# terraform init -migrate-state
#
# The bucket should have versioning enabled, public access blocked, and encryption enabled.
# Native S3 lockfile support is used; DynamoDB locking is not required for this example.

terraform {
  backend "s3" {
    bucket       = "aws-terraform-backend"
    key          = "hub-spoke-arch/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true
  }
}


##### Note, I've edited the original details as it's NOT RECOMMENDED to publish S3 backend to Git repo.
