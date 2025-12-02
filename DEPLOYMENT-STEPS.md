# Deployment Steps - Ready to Deploy!

## ⚠️ Before You Start

You need to update these values in `terraform/terraform.tfvars`:

1. **GitHub Token**: Get from https://github.com/settings/tokens/new
   - Scopes needed: `repo`, `admin:repo_hook`
   
2. **GitHub Username**: Your GitHub username

3. **Repository Name**: Name of your GitHub repository

4. **Database Password**: Change from default

## Option 1: Quick Deploy (Recommended)

If you don't have a GitHub repo yet, you can deploy the infrastructure first and setup GitHub later:

### Step 1: Update terraform.tfvars

```powershell
cd terraform
# Edit terraform.tfvars and update:
# - db_password (required)
# - github_token (can be dummy for now)
# - github_repo_owner (can be dummy for now)
# - github_repo_name (can be dummy for now)
```

### Step 2: Deploy Infrastructure Only

```powershell
# Initialize Terraform
terraform init

# Plan deployment
terraform plan

# Deploy (takes ~15-20 minutes)
terraform apply
```

### Step 3: Configure kubectl

```powershell
# Get the command from Terraform output
terraform output configure_kubectl

# Run it (example):
aws eks update-kubeconfig --name demo-eks-cluster --region eu-north-1
```

### Step 4: Create Database Secret

```powershell
# Create namespace
kubectl create namespace demo-app

# Get RDS endpoint
$DB_HOST = (terraform output -raw rds_endpoint).Split(':')[0]

# Create secret
kubectl create secret generic db-credentials `
    --from-literal=host=$DB_HOST `
    --from-literal=database=appdb `
    --from-literal=username=dbadmin `
    --from-literal=password=TempPassword123! `
    --namespace=demo-app
```

### Step 5: Manual Deploy (Without Pipeline)

```powershell
# Build and push Docker image manually
cd ../app

# Login to ECR
$ECR_URL = terraform output -raw ecr_repository_url
aws ecr get-login-password --region eu-north-1 | docker login --username AWS --password-stdin $ECR_URL

# Build and push
docker build -t $ECR_URL:latest .
docker push $ECR_URL:latest

# Deploy to Kubernetes
cd ../k8s
# Update deployment.yaml with your ECR URL
kubectl apply -f namespace.yaml
kubectl apply -f deployment.yaml
kubectl apply -f service.yaml
```

## Option 2: Full Automated Deploy with GitHub

### Step 1: Setup GitHub Repository

```powershell
.\scripts\setup-github.ps1 -RepoName "my-eks-app" -GitHubUsername "your-username"

# Create repo on GitHub: https://github.com/new
# Then push:
git remote add origin https://github.com/your-username/my-eks-app.git
git push -u origin main
```

### Step 2: Get GitHub Token

1. Go to https://github.com/settings/tokens/new
2. Name: `eks-codepipeline`
3. Scopes: `repo`, `admin:repo_hook`
4. Generate and copy token

### Step 3: Update terraform.tfvars

```hcl
github_token      = "ghp_your_actual_token"
github_repo_owner = "your-github-username"
github_repo_name  = "my-eks-app"
db_password       = "YourSecurePassword123!"
```

### Step 4: Deploy Everything

```powershell
.\scripts\deploy.ps1
```

This will:
- ✅ Deploy all infrastructure
- ✅ Configure kubectl
- ✅ Create database secret
- ✅ Setup CodePipeline

### Step 5: Trigger Pipeline

```powershell
# Make any change and push
echo "# Trigger" >> README.md
git add .
git commit -m "Trigger pipeline"
git push

# Watch pipeline
aws codepipeline get-pipeline-state --name demo-pipeline --region eu-north-1

# Watch pods
kubectl get pods -n demo-app -w
```

## Verification

```powershell
# Check nodes
kubectl get nodes

# Check pods
kubectl get pods -n demo-app

# Get service URL
kubectl get svc demo-app -n demo-app

# Test application
$LB_URL = kubectl get svc demo-app -n demo-app -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
curl http://$LB_URL/
curl http://$LB_URL/health
curl http://$LB_URL/db-check
```

## What Gets Created

### AWS Resources
- ✅ VPC with public/private subnets in 2 AZs
- ✅ NAT Gateways for private subnet internet access
- ✅ EKS Cluster (control plane)
- ✅ EKS Node Group (2x t3.medium instances)
- ✅ RDS PostgreSQL database (db.t3.micro)
- ✅ ECR repository for Docker images
- ✅ CodePipeline for CI/CD
- ✅ CodeBuild project
- ✅ S3 bucket for pipeline artifacts
- ✅ IAM roles and policies
- ✅ Security groups

### Kubernetes Resources
- ✅ Namespace: `demo-app`
- ✅ Deployment: 2 replicas of Node.js app
- ✅ Service: LoadBalancer type
- ✅ Secret: Database credentials

## Estimated Deployment Time

- Terraform init: 1 minute
- VPC creation: 2 minutes
- EKS cluster: 12-15 minutes
- RDS database: 5 minutes
- ECR + CodePipeline: 2 minutes
- **Total: ~20-25 minutes**

## Cost Breakdown

| Resource | Cost/Month |
|----------|------------|
| EKS Control Plane | $73 |
| EC2 Nodes (2x t3.medium) | $60 |
| NAT Gateways (2x) | $65 |
| RDS (db.t3.micro) | $15 |
| Data Transfer | $10 |
| **Total** | **~$223** |

## Cleanup

```powershell
.\scripts\cleanup.ps1
# Type 'destroy' to confirm
```

## Troubleshooting

### Terraform Errors

**Error: Invalid GitHub token**
- Verify token has correct scopes
- Check token hasn't expired

**Error: Insufficient capacity**
- Try different availability zones
- Try different instance type

### Kubernetes Errors

**Pods in ImagePullBackOff**
- Check ECR repository exists
- Verify CodeBuild pushed image
- Check IAM permissions

**Pods in CrashLoopBackOff**
- Check logs: `kubectl logs <pod-name> -n demo-app`
- Verify database secret exists
- Check RDS security group allows EKS access

### Pipeline Errors

**Pipeline not triggering**
- Check GitHub webhook exists
- Verify token permissions
- Check CodePipeline IAM role

**Build fails**
- Check CodeBuild logs in AWS Console
- Verify buildspec.yml syntax
- Check ECR permissions

## Next Steps

1. **Customize Application**: Edit `app/server.js`
2. **Add More Services**: Create additional deployments
3. **Setup Monitoring**: Add CloudWatch Container Insights
4. **Configure Ingress**: Replace LoadBalancer with ALB Ingress
5. **Add Auto-scaling**: Configure HPA for pods
6. **Setup CI/CD**: Add tests to buildspec.yml

## Support

For issues:
1. Check AWS CloudWatch logs
2. Check CodeBuild build logs
3. Check Kubernetes events: `kubectl get events -n demo-app`
4. Review Terraform state: `terraform show`
