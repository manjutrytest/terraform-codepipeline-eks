# Setup GitHub Repository
param(
    [Parameter(Mandatory=$true)]
    [string]$RepoName,
    
    [Parameter(Mandatory=$true)]
    [string]$GitHubUsername
)

$ErrorActionPreference = "Stop"

Write-Host "📦 Setting up GitHub repository" -ForegroundColor Green

# Check if git is installed
if (!(Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Host "❌ Git is not installed!" -ForegroundColor Red
    exit 1
}

# Initialize git if not already
if (!(Test-Path ".git")) {
    Write-Host "🔧 Initializing git repository..." -ForegroundColor Yellow
    git init
    git branch -M main
}

# Create .gitignore
Write-Host "📝 Creating .gitignore..." -ForegroundColor Yellow
@"
# Terraform
.terraform/
*.tfstate
*.tfstate.*
*.tfvars
tfplan
.terraform.lock.hcl

# IDE
.vscode/
.idea/
*.swp
*.swo

# OS
.DS_Store
Thumbs.db

# Node
node_modules/
npm-debug.log
"@ | Out-File -FilePath ".gitignore" -Encoding UTF8

# Add all files
Write-Host "📦 Adding files to git..." -ForegroundColor Yellow
git add .
git commit -m "Initial commit: EKS + CodePipeline infrastructure"

Write-Host "`n✅ Git repository initialized!" -ForegroundColor Green
Write-Host "`n📋 Next steps:" -ForegroundColor Cyan
Write-Host "1. Create a new repository on GitHub: https://github.com/new" -ForegroundColor White
Write-Host "   Repository name: $RepoName" -ForegroundColor Yellow
Write-Host "`n2. Push to GitHub:" -ForegroundColor White
Write-Host "   git remote add origin https://github.com/$GitHubUsername/$RepoName.git" -ForegroundColor Cyan
Write-Host "   git push -u origin main" -ForegroundColor Cyan
Write-Host "`n3. Create a GitHub Personal Access Token:" -ForegroundColor White
Write-Host "   https://github.com/settings/tokens/new" -ForegroundColor Cyan
Write-Host "   Scopes needed: repo, admin:repo_hook" -ForegroundColor Yellow
Write-Host "`n4. Update terraform/terraform.tfvars with:" -ForegroundColor White
Write-Host "   github_token = 'your_token_here'" -ForegroundColor Cyan
Write-Host "   github_repo_owner = '$GitHubUsername'" -ForegroundColor Cyan
Write-Host "   github_repo_name = '$RepoName'" -ForegroundColor Cyan
