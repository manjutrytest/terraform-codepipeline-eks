# Test RDS Connection in Browser

## Application URLs

### Main Application
```
http://a8c92ebc4e8ec44cda42c5b78e54adea-728839038.eu-north-1.elb.amazonaws.com/
```

**Expected Response:**
```json
{
  "message": "Hello from EKS with CodePipeline!",
  "version": "1.0.0",
  "timestamp": "2025-12-02T10:21:24.998Z"
}
```

### Health Check
```
http://a8c92ebc4e8ec44cda42c5b78e54adea-728839038.eu-north-1.elb.amazonaws.com/health
```

**Expected Response:**
```json
{
  "status": "healthy"
}
```

### Database Connection Test (RDS)
```
http://a8c92ebc4e8ec44cda42c5b78e54adea-728839038.eu-north-1.elb.amazonaws.com/db-check
```

**Expected Response (Success):**
```json
{
  "status": "connected",
  "timestamp": "2025-12-02T11:30:45.123Z"
}
```

**Expected Response (Error):**
```json
{
  "status": "error",
  "message": "connection timeout"
}
```

## RDS Database Details

- **Endpoint:** demo-db.c3w0umay4mw7.eu-north-1.rds.amazonaws.com
- **Port:** 5432
- **Database:** appdb
- **Username:** dbadmin
- **Password:** Password142536
- **Engine:** PostgreSQL 15.10

## How to Test

1. **Open your browser**
2. **Copy and paste this URL:**
   ```
   http://a8c92ebc4e8ec44cda42c5b78e54adea-728839038.eu-north-1.elb.amazonaws.com/db-check
   ```
3. **Press Enter**

You should see a JSON response showing the database connection status.

## Troubleshooting

If the `/db-check` endpoint doesn't work:

1. **Check if pods are running:**
   ```powershell
   kubectl get pods -n demo-app
   ```

2. **Check pod logs:**
   ```powershell
   kubectl logs deployment/demo-app -n demo-app
   ```

3. **Verify database secret:**
   ```powershell
   kubectl get secret db-credentials -n demo-app -o yaml
   ```

4. **Test RDS connectivity from pod:**
   ```powershell
   kubectl exec deployment/demo-app -n demo-app -- nc -zv demo-db.c3w0umay4mw7.eu-north-1.rds.amazonaws.com 5432
   ```

## Infrastructure Summary

✅ **VPC** - Custom networking with public/private subnets  
✅ **EKS Cluster** - 2 nodes running (t3.medium)  
✅ **RDS PostgreSQL** - Available and configured  
✅ **ECR Repository** - Container images stored  
✅ **CodePipeline** - Automated CI/CD from GitHub  
✅ **Application** - 2 pods running with LoadBalancer  

**GitHub Repository:** https://github.com/manjutrytest/terraform-codepipeline-eks

**Monthly Cost:** ~$223
