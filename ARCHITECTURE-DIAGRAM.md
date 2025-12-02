# Architecture Diagram - Terraform EKS + CodePipeline

## High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              AWS Cloud (eu-north-1)                          │
│                                                                              │
│  ┌────────────────────────────────────────────────────────────────────────┐ │
│  │                         VPC (10.0.0.0/16)                              │ │
│  │                                                                         │ │
│  │  ┌──────────────────────────┐    ┌──────────────────────────┐         │ │
│  │  │   Availability Zone A    │    │   Availability Zone B    │         │ │
│  │  │                          │    │                          │         │ │
│  │  │  ┌────────────────────┐  │    │  ┌────────────────────┐  │         │ │
│  │  │  │  Public Subnet     │  │    │  │  Public Subnet     │  │         │ │
│  │  │  │  10.0.0.0/20       │  │    │  │  10.0.16.0/20      │  │         │ │
│  │  │  │                    │  │    │  │                    │  │         │ │
│  │  │  │  ┌──────────────┐  │  │    │  │  ┌──────────────┐  │  │         │ │
│  │  │  │  │ NAT Gateway  │  │  │    │  │  │ NAT Gateway  │  │  │         │ │
│  │  │  │  │ + Elastic IP │  │  │    │  │  │ + Elastic IP │  │  │         │ │
│  │  │  │  └──────────────┘  │  │    │  │  └──────────────┘  │  │         │ │
│  │  │  └────────┬───────────┘  │    │  └────────┬───────────┘  │         │ │
│  │  │           │              │    │           │              │         │ │
│  │  │  ┌────────▼───────────┐  │    │  ┌────────▼───────────┐  │         │ │
│  │  │  │  Private Subnet    │  │    │  │  Private Subnet    │  │         │ │
│  │  │  │  10.0.32.0/20      │  │    │  │  10.0.48.0/20      │  │         │ │
│  │  │  │                    │  │    │  │                    │  │         │ │
│  │  │  │  ┌──────────────┐  │  │    │  │  ┌──────────────┐  │  │         │ │
│  │  │  │  │  EKS Node    │  │  │    │  │  │  EKS Node    │  │  │         │ │
│  │  │  │  │  t3.medium   │  │  │    │  │  │  t3.medium   │  │  │         │ │
│  │  │  │  │              │  │  │    │  │  │              │  │  │         │ │
│  │  │  │  │ ┌──────────┐ │  │  │    │  │  │ ┌──────────┐ │  │  │         │ │
│  │  │  │  │ │ Pod: App │ │  │  │    │  │  │ │ Pod: App │ │  │  │         │ │
│  │  │  │  │ └──────────┘ │  │  │    │  │  │ └──────────┘ │  │  │         │ │
│  │  │  │  └──────────────┘  │  │    │  │  └──────────────┘  │  │         │ │
│  │  │  │                    │  │    │  │                    │  │         │ │
│  │  │  │  ┌──────────────┐  │  │    │  │                    │  │         │ │
│  │  │  │  │ RDS Instance │  │  │    │  │                    │  │         │ │
│  │  │  │  │ PostgreSQL   │  │  │    │  │                    │  │         │ │
│  │  │  │  │ 15.10        │  │  │    │  │                    │  │         │ │
│  │  │  │  │ db.t3.micro  │  │  │    │  │                    │  │         │ │
│  │  │  │  └──────────────┘  │  │    │  │                    │  │         │ │
│  │  │  └────────────────────┘  │    │  └────────────────────┘  │         │ │
│  │  └──────────────────────────┘    └──────────────────────────┘         │ │
│  │                                                                         │ │
│  │  ┌────────────────────────────────────────────────────────────┐        │ │
│  │  │              Internet Gateway                               │        │ │
│  │  └────────────────────────────────────────────────────────────┘        │ │
│  │                              │                                          │ │
│  └──────────────────────────────┼──────────────────────────────────────────┘ │
│                                 │                                            │
│                                 ▼                                            │
│                    ┌────────────────────────┐                               │
│                    │   AWS Load Balancer    │                               │
│                    │   (Classic ELB)        │                               │
│                    └────────────────────────┘                               │
│                                                                              │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                      CI/CD Pipeline Services                        │   │
│  │                                                                      │   │
│  │  ┌──────────────┐    ┌──────────────┐    ┌──────────────┐         │   │
│  │  │ CodePipeline │───▶│  CodeBuild   │───▶│     ECR      │         │   │
│  │  │              │    │              │    │  Repository  │         │   │
│  │  │ demo-pipeline│    │  demo-build  │    │  demo-app    │         │   │
│  │  └──────────────┘    └──────────────┘    └──────────────┘         │   │
│  │         │                    │                    │                 │   │
│  │         │                    │                    │                 │   │
│  │         │                    ▼                    │                 │   │
│  │         │            ┌──────────────┐             │                 │   │
│  │         │            │  S3 Bucket   │             │                 │   │
│  │         │            │  Artifacts   │             │                 │   │
│  │         │            └──────────────┘             │                 │   │
│  │         │                                         │                 │   │
│  └─────────┼─────────────────────────────────────────┼─────────────────┘   │
│            │                                         │                     │
│            │                                         ▼                     │
│            │                                    Deploy to EKS              │
│            │                                                               │
└────────────┼───────────────────────────────────────────────────────────────┘
             │
             │
        ┌────▼─────┐
        │  GitHub  │
        │          │
        │ manjutry │
        │   test   │
        └──────────┘
```

## Component Details

### 1. VPC & Networking
- **VPC CIDR:** 10.0.0.0/16
- **Public Subnets:** 2 subnets (10.0.0.0/20, 10.0.16.0/20)
- **Private Subnets:** 2 subnets (10.0.32.0/20, 10.0.48.0/20)
- **NAT Gateways:** 2 (one per AZ for high availability)
- **Internet Gateway:** 1 (for public subnet internet access)

### 2. EKS Cluster
- **Cluster Name:** demo-eks-cluster
- **Version:** 1.28 (upgradeable to 1.31)
- **Node Group:**
  - Instance Type: t3.medium
  - Desired: 2 nodes
  - Min: 2 nodes
  - Max: 4 nodes
- **Networking:** Private subnets only

### 3. RDS Database
- **Engine:** PostgreSQL 15.10
- **Instance Class:** db.t3.micro
- **Storage:** 20GB gp3
- **Database Name:** appdb
- **Endpoint:** demo-db.c3w0umay4mw7.eu-north-1.rds.amazonaws.com
- **Location:** Private subnet (AZ-A)
- **Multi-AZ:** No (single instance)

### 4. Container Registry (ECR)
- **Repository:** demo-app
- **Image Scanning:** Enabled
- **Lifecycle Policy:** Keep last 10 images

### 5. CI/CD Pipeline
- **CodePipeline:** demo-pipeline
- **CodeBuild:** demo-build
- **Source:** GitHub (manjutrytest/terraform-codepipeline-eks)
- **Artifacts:** S3 bucket

### 6. Application
- **Deployment:** 2 replicas
- **Service Type:** LoadBalancer
- **Container Image:** Node.js 18
- **Endpoints:**
  - `/` - Main application
  - `/health` - Health check
  - `/db-check` - Database connectivity test

### 7. Security Groups

```
┌─────────────────────────────────────────────────────┐
│              Security Group Rules                   │
├─────────────────────────────────────────────────────┤
│                                                     │
│  EKS Cluster SG                                     │
│  ├─ Ingress: All from EKS nodes                    │
│  └─ Egress: All                                     │
│                                                     │
│  EKS Node SG                                        │
│  ├─ Ingress: All from cluster SG                   │
│  ├─ Ingress: All from self                         │
│  └─ Egress: All                                     │
│                                                     │
│  RDS SG                                             │
│  ├─ Ingress: Port 5432 from EKS nodes              │
│  └─ Egress: All                                     │
│                                                     │
└─────────────────────────────────────────────────────┘
```

### 8. IAM Roles

```
┌─────────────────────────────────────────────────────┐
│                  IAM Roles                          │
├─────────────────────────────────────────────────────┤
│                                                     │
│  demo-eks-cluster-role                              │
│  └─ Policy: AmazonEKSClusterPolicy                  │
│                                                     │
│  demo-eks-node-role                                 │
│  ├─ Policy: AmazonEKSWorkerNodePolicy               │
│  ├─ Policy: AmazonEKS_CNI_Policy                    │
│  └─ Policy: AmazonEC2ContainerRegistryReadOnly      │
│                                                     │
│  demo-codebuild-role                                │
│  ├─ Permissions: ECR, S3, Logs, EKS                 │
│  └─ Added to EKS aws-auth ConfigMap                 │
│                                                     │
│  demo-codepipeline-role                             │
│  └─ Permissions: S3, CodeBuild, GitHub              │
│                                                     │
└─────────────────────────────────────────────────────┘
```

## Network Flow

### User Traffic Flow
```
Internet User
     │
     ▼
AWS Load Balancer (Port 80)
     │
     ▼
EKS Service (demo-app)
     │
     ▼
Kubernetes Pods (Port 3000)
     │
     ▼
RDS PostgreSQL (Port 5432)
```

### Outbound Traffic Flow
```
EKS Pods
     │
     ▼
NAT Gateway
     │
     ▼
Internet Gateway
     │
     ▼
Internet (for pulling images, etc.)
```

## Cost Breakdown

| Component | Configuration | Monthly Cost |
|-----------|--------------|--------------|
| EKS Control Plane | 1 cluster | $73 |
| EC2 Instances | 2x t3.medium | $60 |
| NAT Gateways | 2x gateways | $65 |
| RDS | db.t3.micro | $15 |
| Data Transfer | Moderate usage | $10 |
| **Total** | | **~$223/month** |

## High Availability Features

- ✅ Multi-AZ deployment (2 availability zones)
- ✅ Multiple EKS nodes (2-4 nodes)
- ✅ Load balancer distributes traffic
- ✅ Auto-scaling capable (2-4 nodes)
- ✅ Redundant NAT gateways
- ⚠️ RDS single instance (can be upgraded to Multi-AZ)

## Security Features

- ✅ Private subnets for EKS nodes and RDS
- ✅ Security groups restrict access
- ✅ IAM roles with least privilege
- ✅ Kubernetes secrets for sensitive data
- ✅ ECR image scanning enabled
- ✅ VPC isolation
