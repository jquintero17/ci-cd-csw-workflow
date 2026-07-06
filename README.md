# ci-cd-csw-workflow

CI/CD pipeline demo for **Cisco Secure Workload (CSW)** on **AWS**.

This repo is an AWS port of the [csw-workflow](https://github.com/kadadhic/csw-workflow)
demo (originally built for GCP). The objective is to demo a CI/CD pipeline that:

1. Builds a demo container app and pushes it to **Amazon ECR** (Elastic Container Registry).
2. Provisions the necessary micro-segmentation policies via **Cisco Secure Workload** (Terraform).
3. Deploys the new version of the container app to an **Amazon EKS** (Elastic Kubernetes Service) cluster.

## Pipeline

The GitHub Actions workflow ([`.github/workflows/terraform_cicd.yml`](.github/workflows/terraform_cicd.yml))
runs three sequential jobs on `push` / `pull_request` to `main`:

| Job | Description | AWS service |
|-----|-------------|-------------|
| `job1` | Build the nginx demo image and push it | Amazon ECR |
| `job2` | `terraform apply` the Cisco Secure Workload policies | Terraform + S3 backend |
| `job3` | Deploy manifests + roll the new image to the cluster | Amazon EKS |

## What changed from the GCP original

| Concern | GCP (original) | AWS (this repo) |
|---------|----------------|-----------------|
| Container registry | Artifact Registry (`asia-south1-docker.pkg.dev`) | Amazon ECR |
| Auth | `google-github-actions/auth` | `aws-actions/configure-aws-credentials` |
| Registry login | `gcloud auth configure-docker` | `aws-actions/amazon-ecr-login` |
| Kubernetes | GKE (`get-gke-credentials`) | EKS (`aws eks update-kubeconfig`) |
| Terraform backend | GCS bucket | S3 bucket + DynamoDB lock |
| CSW scope naming | `...:GCP:...:gke-container-app` | `...:AWS:...:eks-container-app` |

The Cisco Secure Workload Terraform (policies, clusters, enforcement) is cloud-agnostic —
only the scope names and identifiers were renamed from `gke`/`GCP` to `eks`/`AWS`.

## Required GitHub Actions secrets

Configure these under **Settings → Secrets and variables → Actions**:

| Secret | Purpose |
|--------|---------|
| `AWS_ACCESS_KEY_ID` | AWS credentials for ECR + EKS access |
| `AWS_SECRET_ACCESS_KEY` | AWS credentials for ECR + EKS access |
| `AWS_REGION` | e.g. `us-east-1` |
| `ECR_REPOSITORY` | ECR repo name, e.g. `csw-workflow/nginx` |
| `EKS_CLUSTER_NAME` | Target EKS cluster name |
| `TF_VAR_PATH` | Path to Terraform dir, e.g. `terraform-template/csw` |
| `TF_VAR_API_KEY` | Cisco Secure Workload API key |
| `TF_VAR_API_SECRET` | Cisco Secure Workload API secret |
| `TF_VAR_API_URL` | Cisco Secure Workload cluster URL |

> For production, prefer GitHub OIDC (`role-to-assume`) over long-lived
> `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` secrets.

## One-time AWS prerequisites

```bash
# 1. ECR repository
aws ecr create-repository --repository-name csw-workflow/nginx --region us-east-1

# 2. Terraform state backend (S3 + DynamoDB lock)
aws s3api create-bucket --bucket cicd-demo-tfm --region us-east-1
aws dynamodb create-table --table-name cicd-demo-tf-lock \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST --region us-east-1

# 3. An EKS cluster with a `webapp` namespace
kubectl create namespace webapp
```

Update the bucket/region/table in
[`terraform-template/csw/main.tf`](terraform-template/csw/main.tf) to match your account.

## Local test of the container

```bash
docker build -t csw-nginx .
docker run -p 8080:8080 csw-nginx
# open http://localhost:8080
```
