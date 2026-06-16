variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "eu-central-1"
}

variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
  default     = "ml-eks-cluster"
}

variable "cluster_version" {
  description = "Kubernetes version"
  type        = string
  default     = "1.32"
}

variable "vpc_id" {
  description = "VPC ID (passed from root or read from remote state)"
  type        = string
  default     = ""
}

variable "private_subnet_ids" {
  description = "Private subnet IDs for EKS nodes"
  type        = list(string)
  default     = []
}

variable "admin_iam_arn" {
  description = "IAM user or role ARN to grant cluster admin access"
  type        = string
  default     = "arn:aws:iam::891377209132:user/mlops"
}

variable "cpu_node_instance_type" {
  description = "Instance type for CPU node group"
  type        = string
  default     = "t3.micro"
}

variable "gpu_node_instance_type" {
  description = "Instance type for GPU node group (Free Tier simulation)"
  type        = string
  default     = "t3.micro"
}
