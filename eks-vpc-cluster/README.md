# EKS + VPC Terraform Infrastructure

Modular Terraform project that provisions an AWS VPC and an EKS cluster with two managed node groups (CPU and GPU workloads).

## Project Structure

```
eks-vpc-cluster/
├── main.tf          # Root module — calls vpc and eks child modules
├── variables.tf
├── outputs.tf
├── terraform.tf     # Provider + version constraints
├── backend.tf       # S3 remote state for root
├── vpc/             # VPC child module (also usable as standalone root)
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── terraform.tf
│   └── backend.tf
├── eks/             # EKS child module (also usable as standalone root)
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── terraform.tf
│   └── backend.tf
└── README.md
```

## Modules Used

| Module | Version | Purpose |
|--------|---------|---------|
| [terraform-aws-modules/vpc/aws](https://registry.terraform.io/modules/terraform-aws-modules/vpc/aws) | ~> 5.0 | VPC, subnets, NAT Gateway |
| [terraform-aws-modules/eks/aws](https://registry.terraform.io/modules/terraform-aws-modules/eks/aws) | ~> 20.0 | EKS cluster + managed node groups |

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/downloads) >= 1.5.0
- [AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/install-cliv2.html) configured with appropriate permissions
- [kubectl](https://kubernetes.io/docs/tasks/tools/)

## Setup

### 1. Configure AWS credentials

```bash
aws configure
# or use an AWS profile:
export AWS_PROFILE=your-profile
```

## Deploy with Root Module (Recommended)

This deploys VPC and EKS in a single `terraform apply`:

```bash
cd eks-vpc-cluster/
terraform init
terraform plan
terraform apply
```

## Deploy Modules Separately (Standalone)

### Step 1 — Deploy VPC

```bash
cd eks-vpc-cluster/vpc/
terraform init
terraform apply
```

### Step 2 — Deploy EKS

The EKS standalone module reads VPC outputs from remote state automatically.

```bash
cd eks-vpc-cluster/eks/
terraform init
terraform apply
```

## Access the Cluster

After `terraform apply` completes, run the command printed in outputs:

```bash
aws eks --region eu-central-1 update-kubeconfig --name ml-eks-cluster
kubectl get nodes
```

You should see two node groups with nodes in `Ready` state:

```
NAME                                        STATUS   ROLES    AGE
ip-10-0-1-xxx.eu-central-1.compute.internal   Ready    <none>   5m
ip-10-0-2-xxx.eu-central-1.compute.internal   Ready    <none>   5m
ip-10-0-1-yyy.eu-central-1.compute.internal   Ready    <none>   5m
```

## Node Groups

| Group | Instance | Min | Max | Desired | Label |
|-------|----------|-----|-----|---------|-------|
| cpu-nodes | t3.micro | 1 | 3 | 2 | workload=cpu |
| gpu-nodes | t3.micro | 1 | 2 | 1 | workload=gpu |

## Destroy Infrastructure

> **Warning:** This will delete all resources including the EKS cluster and VPC. You may want to keep the S3 state bucket.

```bash
# Root module approach
cd eks-vpc-cluster/
terraform destroy

# Or destroy separately (EKS first, then VPC)
cd eks-vpc-cluster/eks/ && terraform destroy
cd eks-vpc-cluster/vpc/ && terraform destroy
```

## Variables

| Name | Default | Description |
|------|---------|-------------|
| `aws_region` | `eu-central-1` | AWS region |
| `cluster_name` | `ml-eks-cluster` | EKS cluster name |
| `vpc_name` | `ml-vpc` | VPC name |
| `vpc_cidr` | `10.0.0.0/16` | VPC CIDR block |
| `cluster_version` | `1.29` | Kubernetes version |
| `availability_zones` | `[eu-central-1a, eu-central-1b]` | AZs |
