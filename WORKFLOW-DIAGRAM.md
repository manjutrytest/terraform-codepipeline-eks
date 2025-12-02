# Workflow Diagram - CI/CD Pipeline

## Complete CI/CD Workflow

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                         DEVELOPMENT WORKFLOW                                 │
└─────────────────────────────────────────────────────────────────────────────┘

    Developer                    GitHub                   AWS CodePipeline
        │                          │                            │
        │  1. Write Code           │                            │
        │  ─────────────           │                            │
        │                          │                            │
        │  2. Git Commit           │                            │
        │  ──────────────          │                            │
        │                          │                            │
        │  3. Git Push             │                            │
        ├─────────────────────────▶│                            │
        │                          │                            │
        │                          │  4. Webhook Trigger        │
        │                          ├───────────────────────────▶│
        │                          │                            │
        │                          │                            │  SOURCE STAGE
        │                          │  5. Pull Source Code       │  ════════════
        │                          │◀───────────────────────────┤
        │                          │                            │
        │                          │                            ▼
        │                          │                     ┌──────────────┐
        │                          │                     │ CodePipeline │
        │                          │                     │   Starts     │
        │                          │                     └──────┬───────┘
        │                          │                            │
        │                          │                            │
        │                          │                            ▼
        │                          │                     ┌──────────────┐
        │                          │                     │  CodeBuild   │
        │                          │                     │   Triggered  │
        │                          │                     └──────┬───────┘
        │                          │                            │
        │                          │                            │  BUILD STAGE
        │                          │                            │  ═══════════
        │                          │                            │
        │                          │                            ▼
        │                          │              ┌─────────────────────────┐
        │                          │              │  PRE-BUILD PHASE        │
        │                          │              │  ─────────────────      │
        │                          │              │  • Login to ECR         │
        │                          │              │  • Set image tags       │
        │                          │              │  • Update kubeconfig    │
        │                          │              └────────┬────────────────┘
        │                          │                       │
        │                          │                       ▼
        │                          │              ┌─────────────────────────┐
        │                          │              │  BUILD PHASE            │
        │                          │              │  ───────────────        │
        │                          │              │  • Build Docker image   │
        │                          │              │  • Tag image            │
        │                          │              └────────┬────────────────┘
        │                          │                       │
        │                          │                       ▼
        │                          │              ┌─────────────────────────┐
        │                          │              │  POST-BUILD PHASE       │
        │                          │              │  ────────────────       │
        │                          │              │  • Push to ECR          │
        │                          │              │  • Update K8s manifests │
        │                          │              │  • Deploy to EKS        │
        │                          │              └────────┬────────────────┘
        │                          │                       │
        │                          │                       ▼
        │                          │                     ECR
        │                          │              ┌──────────────┐
        │                          │              │ Push Image   │
        │                          │              │ demo-app:tag │
        │                          │              └──────┬───────┘
        │                          │                     │
        │                          │                     ▼
        │                          │                   EKS Cluster
        │                          │              ┌──────────────────┐
        │                          │              │ kubectl apply    │
        │                          │              │ • namespace      │
        │                          │              │ • deployment     │
        │                          │              │ • service        │
        │                          │              └──────┬───────────┘
        │                          │                     │
        │                          │                     ▼
        │                          │              ┌──────────────────┐
        │                          │              │ Rolling Update   │
        │                          │              │ • Pull new image │
        │                          │              │ • Start new pods │
        │                          │              │ • Stop old pods  │
        │                          │              └──────┬───────────┘
        │                          │                     │
        │                          │                     ▼
        │                          │              ┌──────────────────┐
        │                          │              │ Deployment Done  │
        │                          │              │ ✅ Success       │
        │                          │              └──────────────────┘
        │                          │
        │  6. Check Pipeline Status│
        │◀─────────────────────────┤
        │                          │
        │  7. Access Application   │
        ├──────────────────────────┼────────────────────────────────▶
        │                          │                          Load Balancer
        │                          │                                 │
        │                          │                                 ▼
        │                          │                          Application Pods
        │                          │                                 │
        │                          │                                 ▼
        │                          │                          RDS Database
        │                          │
```

## Detailed Pipeline Stages

### Stage 1: Source (GitHub)
```
┌─────────────────────────────────────────────────────┐
│              SOURCE STAGE                           │
├─────────────────────────────────────────────────────┤
│                                                     │
│  Trigger: Push to main branch                      │
│                                                     │
│  Actions:                                           │
│  1. GitHub webhook notifies CodePipeline           │
│  2. CodePipeline pulls latest code                 │
│  3. Creates source artifact                        │
│  4. Stores in S3 bucket                            │
│                                                     │
│  Output: source_output artifact                    │
│                                                     │
│  Duration: ~10 seconds                             │
│                                                     │
└─────────────────────────────────────────────────────┘
```

### Stage 2: Build (CodeBuild)
```
┌─────────────────────────────────────────────────────┐
│              BUILD STAGE                            │
├─────────────────────────────────────────────────────┤
│                                                     │
│  Environment:                                       │
│  • Image: aws/codebuild/standard:7.0                │
│  • Compute: BUILD_GENERAL1_SMALL                    │
│  • Privileged Mode: Enabled (for Docker)            │
│                                                     │
│  ┌─────────────────────────────────────────────┐   │
│  │  PRE-BUILD PHASE                            │   │
│  │  ─────────────────                          │   │
│  │                                             │   │
│  │  1. Login to ECR                            │   │
│  │     aws ecr get-login-password | docker login│  │
│  │                                             │   │
│  │  2. Set Variables                           │   │
│  │     REPOSITORY_URI=$AWS_ACCOUNT_ID.dkr...   │   │
│  │     COMMIT_HASH=$(echo $CODEBUILD_...)      │   │
│  │     IMAGE_TAG=${COMMIT_HASH:=latest}        │   │
│  │                                             │   │
│  │  3. Update kubeconfig                       │   │
│  │     aws eks update-kubeconfig --name ...    │   │
│  │                                             │   │
│  │  Duration: ~30 seconds                      │   │
│  └─────────────────────────────────────────────┘   │
│                                                     │
│  ┌─────────────────────────────────────────────┐   │
│  │  BUILD PHASE                                │   │
│  │  ───────────                                │   │
│  │                                             │   │
│  │  1. Build Docker Image                      │   │
│  │     cd app                                  │   │
│  │     docker build -t $REPOSITORY_URI:latest  │   │
│  │                                             │   │
│  │  2. Tag Image                               │   │
│  │     docker tag $REPOSITORY_URI:latest \     │   │
│  │                $REPOSITORY_URI:$IMAGE_TAG   │   │
│  │                                             │   │
│  │  Duration: ~1-2 minutes                     │   │
│  └─────────────────────────────────────────────┘   │
│                                                     │
│  ┌─────────────────────────────────────────────┐   │
│  │  POST-BUILD PHASE                           │   │
│  │  ────────────────                           │   │
│  │                                             │   │
│  │  1. Push Images to ECR                      │   │
│  │     docker push $REPOSITORY_URI:latest      │   │
│  │     docker push $REPOSITORY_URI:$IMAGE_TAG  │   │
│  │                                             │   │
│  │  2. Update Kubernetes Manifests             │   │
│  │     cd ../k8s                               │   │
│  │     sed "s|IMAGE_URI|$REPOSITORY_URI:..." \ │   │
│  │         deployment.yaml > deployment-...    │   │
│  │                                             │   │
│  │  3. Deploy to EKS                           │   │
│  │     kubectl apply -f namespace.yaml         │   │
│  │     kubectl apply -f deployment-updated.yaml│   │
│  │     kubectl apply -f service.yaml           │   │
│  │                                             │   │
│  │  Duration: ~1-2 minutes                     │   │
│  └─────────────────────────────────────────────┘   │
│                                                     │
│  Total Duration: ~3-5 minutes                      │
│                                                     │
└─────────────────────────────────────────────────────┘
```

## Kubernetes Deployment Flow

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                    KUBERNETES ROLLING UPDATE                                 │
└─────────────────────────────────────────────────────────────────────────────┘

    kubectl apply                EKS Cluster              Application Pods
         │                            │                          │
         │                            │                          │
         │  1. Apply Deployment       │                          │
         ├───────────────────────────▶│                          │
         │                            │                          │
         │                            │  2. Pull New Image       │
         │                            ├─────────────────────────▶│
         │                            │     from ECR             │
         │                            │                          │
         │                            │  3. Create New Pod       │
         │                            │     (demo-app-new-xxx)   │
         │                            ├─────────────────────────▶│
         │                            │                          │
         │                            │  4. Wait for Ready       │
         │                            │     (Health Check)       │
         │                            │◀─────────────────────────┤
         │                            │                          │
         │                            │  5. Create 2nd New Pod   │
         │                            ├─────────────────────────▶│
         │                            │                          │
         │                            │  6. Wait for Ready       │
         │                            │◀─────────────────────────┤
         │                            │                          │
         │                            │  7. Terminate Old Pod 1  │
         │                            │     (demo-app-old-xxx)   │
         │                            ├─────────────────────────▶│
         │                            │                          │
         │                            │  8. Terminate Old Pod 2  │
         │                            ├─────────────────────────▶│
         │                            │                          │
         │                            │  9. Update Complete      │
         │                            │     ✅ 2 New Pods Running│
         │                            │                          │
         │  10. Deployment Success    │                          │
         │◀───────────────────────────┤                          │
         │                            │                          │
```

## Infrastructure Provisioning Workflow

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                    TERRAFORM DEPLOYMENT FLOW                                 │
└─────────────────────────────────────────────────────────────────────────────┘

    Developer              Terraform                  AWS
        │                      │                       │
        │  1. terraform init   │                       │
        ├─────────────────────▶│                       │
        │                      │  Download Providers   │
        │                      │  Initialize Modules   │
        │                      │                       │
        │  2. terraform plan   │                       │
        ├─────────────────────▶│                       │
        │                      │  Calculate Changes    │
        │                      │                       │
        │  3. terraform apply  │                       │
        ├─────────────────────▶│                       │
        │                      │                       │
        │                      │  Create VPC           │
        │                      ├──────────────────────▶│
        │                      │  ✅ VPC Created       │
        │                      │                       │
        │                      │  Create Subnets       │
        │                      ├──────────────────────▶│
        │                      │  ✅ Subnets Created   │
        │                      │                       │
        │                      │  Create NAT Gateways  │
        │                      ├──────────────────────▶│
        │                      │  ✅ NAT GWs Created   │
        │                      │                       │
        │                      │  Create EKS Cluster   │
        │                      ├──────────────────────▶│
        │                      │  ⏳ Creating (12 min) │
        │                      │  ✅ EKS Created       │
        │                      │                       │
        │                      │  Create Node Group    │
        │                      ├──────────────────────▶│
        │                      │  ✅ Nodes Created     │
        │                      │                       │
        │                      │  Create RDS           │
        │                      ├──────────────────────▶│
        │                      │  ⏳ Creating (5 min)  │
        │                      │  ✅ RDS Created       │
        │                      │                       │
        │                      │  Create ECR           │
        │                      ├──────────────────────▶│
        │                      │  ✅ ECR Created       │
        │                      │                       │
        │                      │  Create CodePipeline  │
        │                      ├──────────────────────▶│
        │                      │  ✅ Pipeline Created  │
        │                      │                       │
        │  4. Deployment Done  │                       │
        │◀─────────────────────┤                       │
        │                      │                       │
        │  Total: ~20-25 min   │                       │
        │                      │                       │
```

## Application Request Flow

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                      USER REQUEST FLOW                                       │
└─────────────────────────────────────────────────────────────────────────────┘

    User Browser          Load Balancer         EKS Pod           RDS Database
        │                      │                   │                    │
        │  1. HTTP Request     │                   │                    │
        │  GET /db-check       │                   │                    │
        ├─────────────────────▶│                   │                    │
        │                      │                   │                    │
        │                      │  2. Route Request │                    │
        │                      ├──────────────────▶│                    │
        │                      │                   │                    │
        │                      │                   │  3. Query Database │
        │                      │                   ├───────────────────▶│
        │                      │                   │                    │
        │                      │                   │  4. Return Result  │
        │                      │                   │◀───────────────────┤
        │                      │                   │  SELECT NOW()      │
        │                      │                   │                    │
        │                      │  5. HTTP Response │                    │
        │                      │◀──────────────────┤                    │
        │                      │  {status:         │                    │
        │                      │   "connected"}    │                    │
        │                      │                   │                    │
        │  6. Display Result   │                   │                    │
        │◀─────────────────────┤                   │                    │
        │  JSON Response       │                   │                    │
        │                      │                   │                    │
```

## Monitoring & Troubleshooting Flow

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                    MONITORING WORKFLOW                                       │
└─────────────────────────────────────────────────────────────────────────────┘

    Developer              AWS Console            Kubernetes
        │                      │                       │
        │  Check Pipeline      │                       │
        ├─────────────────────▶│                       │
        │  CodePipeline Status │                       │
        │                      │                       │
        │  Check Build Logs    │                       │
        ├─────────────────────▶│                       │
        │  CodeBuild Logs      │                       │
        │                      │                       │
        │  kubectl get pods    │                       │
        ├──────────────────────┼──────────────────────▶│
        │                      │  Pod Status           │
        │                      │                       │
        │  kubectl logs        │                       │
        ├──────────────────────┼──────────────────────▶│
        │                      │  Application Logs     │
        │                      │                       │
        │  kubectl describe    │                       │
        ├──────────────────────┼──────────────────────▶│
        │                      │  Detailed Events      │
        │                      │                       │
```

## Timeline Summary

| Phase | Duration | Description |
|-------|----------|-------------|
| **Initial Deployment** | 20-25 min | Terraform creates all infrastructure |
| **Code Push** | < 1 sec | Developer pushes to GitHub |
| **Pipeline Trigger** | 5-10 sec | GitHub webhook triggers CodePipeline |
| **Source Stage** | 10 sec | Pull code from GitHub |
| **Build Stage** | 3-5 min | Build, push, and deploy |
| **Rolling Update** | 1-2 min | Kubernetes updates pods |
| **Total CI/CD** | 5-8 min | From push to deployment |

## Key Features

✅ **Automated CI/CD** - Push to GitHub triggers automatic deployment  
✅ **Zero Downtime** - Rolling updates ensure continuous availability  
✅ **Infrastructure as Code** - Everything defined in Terraform  
✅ **Scalable** - Auto-scaling from 2-4 nodes  
✅ **Secure** - Private subnets, security groups, IAM roles  
✅ **Observable** - CloudWatch logs, kubectl commands  
