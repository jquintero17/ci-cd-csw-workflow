# ci-cd-csw-workflow

CI/CD pipeline demo for **Cisco Secure Workload (CSW)** on **AWS**.

The objective is to demo a CI/CD pipeline that:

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

## How the pipeline is triggered

The pipeline runs on **GitHub Actions** — the same trigger model you use today,
independent of the target cloud. The build/deploy jobs target AWS (ECR + EKS),
but *what starts the pipeline* is still Git events on this repo:

```yaml
on:
  push:
    branches: [ main ]        # any commit/merge to main runs the full pipeline
  pull_request:
    branches: [ main ]        # PRs run the pipeline for validation
```

So the trigger is unchanged from a GCP setup: push or merge to `main` (or open a
PR against it) and GitHub Actions runs `job1 → job2 → job3`. You can also add:

- **`workflow_dispatch`** — a manual "Run workflow" button in the Actions tab.
- **`schedule`** — cron-based runs.
- **`push: tags`** — trigger only on release tags (e.g. `v*`).

GitHub Actions authenticates *into* AWS at runtime (via the
`aws-actions/configure-aws-credentials` step) using the repo secrets below — no
AWS-side trigger wiring is required.

> **Optional — AWS-native triggering:** if you'd rather orchestrate inside AWS
> instead of GitHub Actions, the equivalent is **AWS CodePipeline** (source stage
> connected to this GitHub repo via a CodeStar connection) driving **CodeBuild**
> stages for the build, `terraform apply`, and `kubectl` deploy. That moves the
> trigger from `.github/workflows/` into a CodePipeline source webhook. This repo
> uses GitHub Actions; CodePipeline is noted only as an alternative.

## Required GitHub Actions secrets

Configure these under **Settings → Secrets and variables → Actions**:

| Secret | Purpose |
|--------|---------|
| `AWS_ACCESS_KEY_ID` | AWS credentials for ECR + EKS access |
| `AWS_SECRET_ACCESS_KEY` | AWS credentials for ECR + EKS access |
| `AWS_REGION` | e.g. `us-east-1` |
| `ECR_REPOSITORY` | ECR repo name, e.g. `csw-demo/nginx` |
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
aws ecr create-repository --repository-name csw-demo/nginx --region us-east-1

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
