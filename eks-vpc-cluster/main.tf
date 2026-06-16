module "vpc" {
  source = "./vpc"

  aws_region         = var.aws_region
  vpc_name           = var.vpc_name
  vpc_cidr           = var.vpc_cidr
  availability_zones = var.availability_zones
  private_subnets    = var.private_subnets
  public_subnets     = var.public_subnets
  cluster_name       = var.cluster_name
}

module "eks" {
  source = "./eks"

  aws_region         = var.aws_region
  cluster_name       = var.cluster_name
  cluster_version    = var.cluster_version
  vpc_id             = module.vpc.vpc_id
  private_subnet_ids = module.vpc.private_subnet_ids
  admin_iam_arn      = var.admin_iam_arn

}
