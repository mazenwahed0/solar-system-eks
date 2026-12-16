# Remote state stored in S3 with native lockfile (no DynamoDB table needed)
terraform {
  backend "s3" {
    bucket       = "s3-route-c5-cicd-terraform-project"
    key          = "solar-system-eks/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
