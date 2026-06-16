module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 20.0"

  cluster_name    = var.cluster_name
  cluster_version = var.cluster_version

  vpc_id     = var.vpc_id
  subnet_ids = var.private_subnet_ids

  cluster_endpoint_public_access = true

  eks_managed_node_groups = {
    cpu-nodes = {
      instance_types = [var.cpu_node_instance_type]
      min_size       = 1
      max_size       = 3
      desired_size   = 2

      labels = {
        workload = "cpu"
        role     = "worker"
      }

      tags = {
        NodeGroup = "cpu-nodes"
      }
    }

    gpu-nodes = {
      instance_types = [var.gpu_node_instance_type]
      min_size       = 1
      max_size       = 2
      desired_size   = 1

      labels = {
        workload = "gpu"
        role     = "worker"
      }

      tags = {
        NodeGroup = "gpu-nodes"
      }
    }
  }

  access_entries = {
    admin = {
      principal_arn = var.admin_iam_arn
      policy_associations = {
        admin = {
          policy_arn   = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = { type = "cluster" }
        }
      }
    }
  }

  tags = {
    Environment = "ml"
    ManagedBy   = "terraform"
  }
}
