# Quick Start Guide

Get your EKS + CodePipeline infrastructure running in 15 minutes!

## Prerequisites Check

```powershell
# Verify AWS CLI
aws --version

# Verify Terraform
terraform --version

# Verify kubectl
kubectl version --client

# Verify AWS credentials
aws sts get-caller-identity
```

## Step-by-Step Deployment

### 1. Create GitHub Repository (5 minutes)

```powershell
# Initialize and setup GitHub
.\scripts\setup-github.ps1 -RepoName "my-eks-app" -GitHubUsername "your-username"
```

Then:
1. Go to https://github.com/new
2. Create repository named `my-eks-app`
3. Run these commands:
```powershell
git remote add origin https://github.com/your-username/my-eks-app.git
git push -u origin main
```

### 2. Get GitHub Token (2 minutes)

1. Go to https://github.com/settings/tokens/new
2. Name: `eks-codepipeline`
3. Select scopes:
   - ✅ `repo` (all)
   - ✅ `admin:repo_hook` (all)
4. Click "Generate token"
5. **Copy the token** (you won't see it again!)

### 3. Configure Terraform (3 minutes)

```powershell
cd terraform
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars`:
```hcl
project_name = "demo"
aws_region   = "eu-north-1"

# Change these!
db_password       = "YourSecurePassword123!"
github_token      = "ghp_your_token_here"
github_repo_owner = "your-github-username"
github_repo_name  = "my-eks-app"
```

### 4. Deploy Infrastructure (15-20 minutes)

```powershell
cd ..
.\scripts\deploy.ps1
```

When prompted, type `yes` to confirm.

**What's happening:**
- ⏳ VPC creation (2 min)
- ⏳ EKS cluster (12-15 min)
- ⏳ RDS database (5 min)
- ⏳ ECR + CodePipeline (2 min)

### 5. Verify Deployment (2 minutes)

```powershell
# Check EKS nodes
kubectl get nodes

# Should show 2 nodes in Ready state
```

### 6. Trigger First Deployment (5 minutes)

```powershell
# Make a small change to trigger pipeline
echo "# Updated" >> README.md
git add .
git commit -m "Trigger pipeline"
git push
```

Watch the pipeline:
```powershell
# Check pipeline status
aws codepipeline get-pipeline-state --name demo-pipeline --region eu-north-1

# Wait for pods to start (2-3 minutes)
kubectl get pods -n demo-app -w
```

### 7. Access Your Application

```powershell
# Get LoadBalancer URL
kubectl get svc demo-app -n demo-app

# Wait for EXTERNAL-IP (2-3 minutes)
# Then test:
curl http://<EXTERNAL-IP>/
curl http://<EXTERNAL-IP>/health
curl http://<EXTERNAL-IP>/db-check
```

## Success! 🎉

Your infrastructure is now running:
- ✅ EKS cluster with 2 nodes
- ✅ RDS PostgreSQL database
- ✅ Automated CI/CD pipeline
- ✅ Application deployed and accessible

## What's Next?

### Modify the Application

Edit `app/server.js`, commit, and push:
```powershell
# Edit app/server.js
git add app/server.js
git commit -m "Update application"
git push
```

CodePipeline will automatically:
1. Build new Docker image
2. Push to ECR
3. Deploy to EKS
4. Roll out new pods

### Monitor Your Application

```powershell
# View logs
kubectl logs -f deployment/demo-app -n demo-app

# View pod details
kubectl describe pod <pod-name> -n demo-app

# View pipeline
aws codepipeline get-pipeline-state --name demo-pipeline
```

### Scale Your Application

```powershell
# Scale to 4 replicas
kubectl scale deployment demo-app --replicas=4 -n demo-app

# Verify
kubectl get pods -n demo-app
```

## Cleanup

When you're done:
```powershell
.\scripts\cleanup.ps1
```

Type `destroy` to confirm.

## Troubleshooting

### Pipeline not triggering?
- Check GitHub webhook: Repository → Settings → Webhooks
- Verify GitHub token has correct permissions

### Pods not starting?
```powershell
# Check pod events
kubectl describe pod <pod-name> -n demo-app

# Check if secret exists
kubectl get secret db-credentials -n demo-app
```

### Can't access application?
```powershell
# Check service
kubectl get svc demo-app -n demo-app

# Check if LoadBalancer is provisioned
kubectl describe svc demo-app -n demo-app
```

## Cost Reminder

This infrastructure costs approximately **$223/month**:
- EKS: $73/month
- EC2 (2x t3.medium): $60/month
- NAT Gateways: $65/month
- RDS: $15/month
- Other: $10/month

**Remember to run cleanup when done testing!**
