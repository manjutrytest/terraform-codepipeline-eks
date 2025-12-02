# Deploy Terraform EKS Infrastructure
param(
    [string]$Region = "eu-north-1"
)

$ErrorActionPreference = "Stop"

Write-Host "🚀 Starting Terraform EKS + CodePipeline Deployment" -ForegroundColor Green
Write-Host "Region: $Region" -ForegroundColor Cyan

# Check prerequisites
Write-Host "`n📋 Checking prerequisites..." -ForegroundColor Yellow
$commands = @("terraform", "aws", "kubectl")
foreach ($cmd in $commands) {
    if (!(Get-Command $cmd -ErrorAction SilentlyContinue)) {
        Write-Host "❌ $cmd is not installed!" -ForegroundColor Red
        exit 1
    }
}
Write-Host "✅ All prerequisites met" -ForegroundColor Green

# Check if terraform.tfvars exists
if (!(Test-Path "terraform/terraform.tfvars")) {
    Write-Host "`n⚠️  terraform.tfvars not found!" -ForegroundColor Yellow
    Write-Host "Please create terraform/terraform.tfvars from terraform.tfvars.example" -ForegroundColor Yellow
    Write-Host "Update the following values:" -ForegroundColor Yellow
    Write-Host "  - db_password" -ForegroundColor Cyan
    Write-Host "  - github_token" -ForegroundColor Cyan
    Write-Host "  - github_repo_owner" -ForegroundColor Cyan
    Write-Host "  - github_repo_name" -ForegroundColor Cyan
    exit 1
}

# Initialize Terraform
Write-Host "`n🔧 Initializing Terraform..." -ForegroundColor Yellow
Set-Location terraform
terraform init

# Validate configuration
Write-Host "`n✅ Validating Terraform configuration..." -ForegroundColor Yellow
terraform validate

# Plan deployment
Write-Host "`n📝 Planning deployment..." -ForegroundColor Yellow
terraform plan -out=tfplan

# Confirm deployment
Write-Host "`n⚠️  Ready to deploy infrastructure" -ForegroundColor Yellow
Write-Host "This will create:" -ForegroundColor Cyan
Write-Host "  - VPC with public/private subnets" -ForegroundColor White
Write-Host "  - EKS cluster with managed node group" -ForegroundColor White
Write-Host "  - RDS PostgreSQL database" -ForegroundColor White
Write-Host "  - ECR repository" -ForegroundColor White
Write-Host "  - CodePipeline + CodeBuild" -ForegroundColor White
Write-Host "`nEstimated cost: ~`$180/month" -ForegroundColor Yellow

$confirm = Read-Host "`nProceed with deployment? (yes/no)"
if ($confirm -ne "yes") {
    Write-Host "Deployment cancelled" -ForegroundColor Red
    exit 0
}

# Apply Terraform
Write-Host "`n🚀 Deploying infrastructure..." -ForegroundColor Green
terraform apply tfplan

# Get outputs
Write-Host "`n📊 Getting deployment outputs..." -ForegroundColor Yellow
$clusterName = terraform output -raw eks_cluster_name
$ecrUrl = terraform output -raw ecr_repository_url
$dbEndpoint = terraform output -raw rds_endpoint

# Configure kubectl
Write-Host "`n⚙️  Configuring kubectl..." -ForegroundColor Yellow
aws eks update-kubeconfig --name $clusterName --region $Region

# Create database secret in Kubernetes
Write-Host "`n🔐 Creating database secret..." -ForegroundColor Yellow
$dbPassword = terraform output -raw db_password
$dbHost = ($dbEndpoint -split ":")[0]
$dbName = terraform output -raw db_name
$dbUser = "dbadmin"

kubectl create namespace demo-app --dry-run=client -o yaml | kubectl apply -f -
kubectl create secret generic db-credentials `
    --from-literal=host=$dbHost `
    --from-literal=database=$dbName `
    --from-literal=username=$dbUser `
    --from-literal=password=$dbPassword `
    --namespace=demo-app `
    --dry-run=client -o yaml | kubectl apply -f -

Write-Host "`n✅ Deployment Complete!" -ForegroundColor Green
Write-Host "`n📋 Deployment Summary:" -ForegroundColor Cyan
Write-Host "  EKS Cluster: $clusterName" -ForegroundColor White
Write-Host "  ECR Repository: $ecrUrl" -ForegroundColor White
Write-Host "  RDS Endpoint: $dbEndpoint" -ForegroundColor White

Write-Host "`n🔍 Next Steps:" -ForegroundColor Yellow
Write-Host "1. Push your code to GitHub to trigger the pipeline" -ForegroundColor White
Write-Host "2. Monitor pipeline: aws codepipeline get-pipeline-state --name demo-pipeline --region $Region" -ForegroundColor White
Write-Host "3. Check pods: kubectl get pods -n demo-app" -ForegroundColor White
Write-Host "4. Get service URL: kubectl get svc -n demo-app" -ForegroundColor White

Set-Location ..
