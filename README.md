# Terraform EKS + CodePipeline Infrastructure

Complete production-ready AWS infrastructure using Terraform with EKS cluster and CodePipeline for automated CI/CD.

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                         AWS Cloud                            │
│  ┌───────────────────────────────────────────────────────┐  │
│  │                    VPC (10.0.0.0/16)                  │  │
│  │  ┌─────────────────┐      ┌─────────────────┐        │  │
│  │  │  Public Subnet  │      │  Public Subnet  │        │  │
│  │  │   (AZ-1)        │      │   (AZ-2)        │        │  │
│  │  │  NAT Gateway    │      │  NAT Gateway    │        │  │
│  │  └────────┬────────┘      └────────┬────────┘        │  │
│  │           │                        │                  │  │
│  │  ┌────────▼────────┐      ┌───────▼─────────┐        │  │
│  │  │ Private Subnet  │      │ Private Subnet  │        │  │
│  │  │   (AZ-1)        │      │   (AZ-2)        │        │  │
│  │  │                 │      │                 │        │  │
│  │  │  ┌───────────┐  │      │  ┌───────────┐ │        │  │
│  │  │  │ EKS Nodes │  │      │  │ EKS Nodes │ │        │  │
│  │  │  └───────────┘  │      │  └───────────┘ │        │  │
│  │  │                 │      │                 │        │  │
│  │  │  ┌───────────┐  │      │                 │        │  │
│  │  │  │    RDS    │  │      │                 │        │  │
│  │  │  │ PostgreSQL│  │      │                 │        │  │
│  │  │  └───────────┘  │      │                 │        │  │
│  │  └─────────────────┘      └─────────────────┘        │  │
│  └───────────────────────────────────────────────────────┘  │
│                                                              │
│  ┌──────────────┐   ┌──────────────┐   ┌──────────────┐   │
│  │   ECR        │   │ CodePipeline │   │  CodeBuild   │   │
│  │  Repository  │◄──┤   Pipeline   │◄──┤   Project    │   │
│  └──────────────┘   └──────────────┘   └──────────────┘   │
│                            ▲                                │
└────────────────────────────┼────────────────────────────────┘
                             │
                      ┌──────▼──────┐
                      │   GitHub    │
                      │  Repository │
                      └─────────────┘
```

### Components

- **VPC**: Custom VPC with public/private subnets across 2 AZs
- **EKS**: Managed Kubernetes cluster (v1.28) with managed node groups
- **RDS**: PostgreSQL 15.4 database in private subnets
- **ECR**: Private container registry for Docker images
- **CodePipeline**: Automated CI/CD pipeline triggered by GitHub commits
- **CodeBuild**: Builds Docker images and deploys to EKS
- **LoadBalancer**: Kubernetes service with AWS LoadBalancer

## 📋 Prerequisites

- **AWS CLI** configured with credentials
- **Terraform** >= 1.0
- **kubectl** for Kubernetes management
- **Git** for version control
- **GitHub account** with personal access token
- **Docker** (optional, for local testing)

## 🚀 Quick Start

### Step 1: Setup GitHub Repository

```powershell
# Run the setup script
.\scripts\setup-github.ps1 -RepoName "my-eks-app" -GitHubUsername "your-username"

# Follow the instructions to create GitHub repo and push code
```

### Step 2: Configure Terraform Variables

```powershell
cd terraform
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with your values:
```hcl
project_name = "demo"
aws_region   = "eu-north-1"

# Database credentials
db_password = "YourSecurePassword123!"

# GitHub configuration
github_token      = "ghp_your_github_token_here"
github_repo_owner = "your-github-username"
github_repo_name  = "your-repo-name"
github_branch     = "main"
```

### Step 3: Deploy Infrastructure

```powershell
# Deploy everything
.\scripts\deploy.ps1

# This will:
# - Create VPC and networking
# - Deploy EKS cluster (~15 minutes)
# - Create RDS database
# - Setup ECR repository
# - Configure CodePipeline
# - Setup kubectl access
```

### Step 4: Verify Deployment

```powershell
# Check EKS nodes
kubectl get nodes

# Check namespaces
kubectl get namespaces

# Wait for pipeline to complete (after pushing to GitHub)
kubectl get pods -n demo-app

# Get application URL
kubectl get svc -n demo-app
```

## 📁 Project Structure

```
terraform-eks-codepipeline/
├── terraform/
│   ├── modules/
│   │   ├── vpc/              # VPC with public/private subnets
│   │   ├── eks/              # EKS cluster and node groups
│   │   ├── ecr/              # Container registry
│   │   ├── rds/              # PostgreSQL database
│   │   ├── iam/              # IAM roles and policies
│   │   └── codepipeline/     # CI/CD pipeline
│   ├── main.tf               # Main Terraform config
│   ├── variables.tf          # Input variables
│   ├── outputs.tf            # Output values
│   └── terraform.tfvars      # Your configuration (gitignored)
├── app/
│   ├── server.js             # Node.js application
│   ├── package.json          # Dependencies
│   └── Dockerfile            # Container image
├── k8s/
│   ├── namespace.yaml        # Kubernetes namespace
│   ├── deployment.yaml       # Application deployment
│   └── service.yaml          # LoadBalancer service
├── buildspec.yml             # CodeBuild instructions
├── scripts/
│   ├── deploy.ps1            # Deployment script
│   ├── cleanup.ps1           # Cleanup script
│   └── setup-github.ps1      # GitHub setup helper
└── README.md
```

## 🔄 CI/CD Pipeline Flow

1. **Developer pushes code** to GitHub main branch
2. **CodePipeline detects** the change automatically
3. **CodeBuild starts**:
   - Pulls source code
   - Builds Docker image
   - Pushes to ECR
   - Updates kubeconfig
   - Deploys to EKS using kubectl
4. **Kubernetes** rolls out new pods
5. **LoadBalancer** routes traffic to new version

## 🧪 Testing the Application

```powershell
# Get the LoadBalancer URL
$LB_URL = kubectl get svc demo-app -n demo-app -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'

# Test endpoints
curl http://$LB_URL/
curl http://$LB_URL/health
curl http://$LB_URL/db-check
```

## 📊 Monitoring

```powershell
# View pipeline status
aws codepipeline get-pipeline-state --name demo-pipeline --region eu-north-1

# View CodeBuild logs
aws codebuild batch-get-builds --ids <build-id> --region eu-north-1

# View pod logs
kubectl logs -f deployment/demo-app -n demo-app

# View pod status
kubectl describe pod <pod-name> -n demo-app
```

## 🔧 Troubleshooting

### Pipeline fails at build stage
```powershell
# Check CodeBuild logs
aws codebuild batch-get-builds --ids $(aws codepipeline get-pipeline-state --name demo-pipeline --query 'stageStates[1].actionStates[0].latestExecution.externalExecutionId' --output text) --region eu-north-1
```

### Pods not starting
```powershell
# Check pod events
kubectl describe pod <pod-name> -n demo-app

# Check if secret exists
kubectl get secret db-credentials -n demo-app
```

### Database connection issues
```powershell
# Verify RDS endpoint
terraform output rds_endpoint

# Check security groups allow traffic from EKS nodes
```

## 🧹 Cleanup

```powershell
# Destroy all infrastructure
.\scripts\cleanup.ps1

# Type 'destroy' when prompted
```

## 💰 Cost Estimate

| Service | Configuration | Monthly Cost |
|---------|--------------|--------------|
| EKS Cluster | Control plane | ~$73 |
| EC2 Nodes | 2x t3.medium | ~$60 |
| RDS | db.t3.micro | ~$15 |
| NAT Gateway | 2x gateways | ~$65 |
| Data Transfer | Moderate | ~$10 |
| **Total** | | **~$223/month** |

## 🔐 Security Best Practices

- ✅ RDS in private subnets only
- ✅ EKS nodes in private subnets
- ✅ Security groups restrict access
- ✅ Database credentials stored in Kubernetes secrets
- ✅ ECR image scanning enabled
- ✅ IAM roles follow least privilege

## 📚 Additional Resources

- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [EKS Best Practices](https://aws.github.io/aws-eks-best-practices/)
- [CodePipeline Documentation](https://docs.aws.amazon.com/codepipeline/)

## 🤝 Contributing

Feel free to customize this infrastructure for your needs. Key areas to modify:

- `app/server.js` - Your application code
- `k8s/*.yaml` - Kubernetes configurations
- `terraform/variables.tf` - Infrastructure parameters
- `buildspec.yml` - Build process
