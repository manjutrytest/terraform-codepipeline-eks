# Cleanup Terraform Infrastructure
param(
    [string]$Region = "eu-north-1"
)

$ErrorActionPreference = "Stop"

Write-Host "🧹 Starting Infrastructure Cleanup" -ForegroundColor Yellow

# Confirm cleanup
Write-Host "`n⚠️  WARNING: This will destroy all infrastructure!" -ForegroundColor Red
Write-Host "This includes:" -ForegroundColor Yellow
Write-Host "  - EKS cluster and all workloads" -ForegroundColor White
Write-Host "  - RDS database (all data will be lost)" -ForegroundColor White
Write-Host "  - ECR repository and images" -ForegroundColor White
Write-Host "  - CodePipeline and artifacts" -ForegroundColor White
Write-Host "  - VPC and networking" -ForegroundColor White

$confirm = Read-Host "`nType 'destroy' to confirm"
if ($confirm -ne "destroy") {
    Write-Host "Cleanup cancelled" -ForegroundColor Green
    exit 0
}

Set-Location terraform

# Get cluster name before destroying
try {
    $clusterName = terraform output -raw eks_cluster_name
    
    # Delete Kubernetes resources first
    Write-Host "`n🗑️  Deleting Kubernetes resources..." -ForegroundColor Yellow
    kubectl delete namespace demo-app --ignore-not-found=true
    
    # Wait for LoadBalancer to be deleted
    Write-Host "⏳ Waiting for LoadBalancer to be deleted..." -ForegroundColor Yellow
    Start-Sleep -Seconds 30
} catch {
    Write-Host "⚠️  Could not clean up Kubernetes resources" -ForegroundColor Yellow
}

# Destroy Terraform infrastructure
Write-Host "`n💥 Destroying Terraform infrastructure..." -ForegroundColor Red
terraform destroy -auto-approve

Write-Host "`n✅ Cleanup Complete!" -ForegroundColor Green

Set-Location ..
