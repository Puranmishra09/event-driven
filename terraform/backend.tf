terraform {
  backend "s3" {
    bucket       = "terraform-state-file-puran"
    key          = "event-driven/terraform.tfstate"
    region       = "us-east-2"
    use_lockfile = true
    encrypt      = true
  }
}
