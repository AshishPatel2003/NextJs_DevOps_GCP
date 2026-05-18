#!/usr/bin/env bash

# =========================================================================================
# Enterprise GCP Cloud Run & Workload Identity Federation (OIDC) Setup Script
# =========================================================================================
# This script automates the provisioning of IAM Service Accounts, Artifact Registry,
# and Workload Identity Federation on Google Cloud Platform for safe, passwordless CI/CD.
# =========================================================================================

set -euo pipefail

# ANSI color codes for premium terminal output
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0;68m' # No Color
CLEAR='\033[0m'

echo -e "${BLUE}==============================================================${CLEAR}"
echo -e "${BLUE}   Enterprise GCP Cloud Run Setup & OIDC Provisioner          ${CLEAR}"
echo -e "${BLUE}==============================================================${CLEAR}"

# 1. Validation & Inputs
if ! command -v gcloud &> /dev/null; then
    echo -e "${RED}Error: 'gcloud' CLI is not installed.${CLEAR}"
    echo -e "Please install the Google Cloud SDK: https://cloud.google.com/sdk/docs/install"
    exit 1
fi

# Ensure user is logged in
CURRENT_USER=$(gcloud auth list --filter=status:ACTIVE --format="value(account)" 2>/dev/null || true)
if [ -z "$CURRENT_USER" ]; then
    echo -e "${YELLOW}Warning: No active gcloud session detected.${CLEAR}"
    echo -e "Please log in by running: ${GREEN}gcloud auth login${CLEAR}"
    exit 1
fi

# Prompt for configuration variables
read -p "Enter your GCP Project ID: " GCP_PROJECT_ID
if [ -z "$GCP_PROJECT_ID" ]; then
    echo -e "${RED}Project ID cannot be empty.${CLEAR}"
    exit 1
fi

read -p "Enter your GitHub Repo in 'owner/repo' format (e.g. Octocat/Hello-World): " GITHUB_REPO
if [ -z "$GITHUB_REPO" ]; then
    echo -e "${RED}GitHub Repository cannot be empty.${CLEAR}"
    exit 1
fi  

read -p "Enter preferred GCP region [default: asia-south1]: " GCP_REGION
GCP_REGION=${GCP_REGION:-asia-south1}

echo -e "\n${BLUE}Verifying connection and active project details...${CLEAR}"
gcloud config set project "$GCP_PROJECT_ID" --quiet

# Retrieve project number (critical for construct OIDC resource paths)
echo -e "${BLUE}Fetching GCP Project Number...${CLEAR}"
GCP_PROJECT_NUMBER=$(gcloud projects describe "$GCP_PROJECT_ID" --format="value(projectNumber)")
echo -e "${GREEN}Project Number: $GCP_PROJECT_NUMBER${CLEAR}"

# 2. Enable APIs
echo -e "\n${YELLOW}Step 1: Enabling Google Cloud APIs (this might take a minute)...${CLEAR}"
gcloud services enable \
    artifactregistry.googleapis.com \
    run.googleapis.com \
    iam.googleapis.com \
    iamcredentials.googleapis.com \
    --quiet
echo -e "${GREEN}✓ Core APIs enabled successfully!${CLEAR}"

# 3. Create Artifact Registry
echo -e "\n${YELLOW}Step 2: Provisioning Artifact Registry Docker Repository...${CLEAR}"
if gcloud artifacts repositories describe nextjs-app --location="$GCP_REGION" &>/dev/null; then
    echo -e "${BLUE}Artifact Registry 'nextjs-app' already exists in $GCP_REGION.${CLEAR}"
else
    gcloud artifacts repositories create nextjs-app \
        --repository-format=docker \
        --location="$GCP_REGION" \
        --description="Docker repository for Next.js deployments" \
        --quiet
    echo -e "${GREEN}✓ Artifact Registry repository 'nextjs-app' created in $GCP_REGION!${CLEAR}"
fi

# 4. Create Service Account
echo -e "\n${YELLOW}Step 3: Creating GitHub Deployer Service Account...${CLEAR}"
DEPLOYER_SA_EMAIL="github-actions-deployer@$GCP_PROJECT_ID.iam.gserviceaccount.com"
if gcloud iam service-accounts describe "$DEPLOYER_SA_EMAIL" &>/dev/null; then
    echo -e "${BLUE}Service Account 'github-actions-deployer' already exists.${CLEAR}"
else
    gcloud iam service-accounts create github-actions-deployer \
        --display-name="GitHub Actions Deployer" \
        --quiet
    echo -e "${GREEN}✓ Service Account 'github-actions-deployer' created!${CLEAR}"
fi

# 5. Bind Service Account IAM Roles (Least-Privilege Principles)
echo -e "\n${YELLOW}Step 4: Setting up IAM Role Bindings (Least-Privilege)...${CLEAR}"

# Grant run.admin to let GHA deploy Cloud Run services
gcloud projects add-iam-policy-binding "$GCP_PROJECT_ID" \
    --member="serviceAccount:$DEPLOYER_SA_EMAIL" \
    --role="roles/run.admin" \
    --quiet >/dev/null

# Grant artifactregistry.writer to let GHA push Docker images
gcloud projects add-iam-policy-binding "$GCP_PROJECT_ID" \
    --member="serviceAccount:$DEPLOYER_SA_EMAIL" \
    --role="roles/artifactregistry.writer" \
    --quiet >/dev/null

# Grant serviceAccountUser on default compute SA to let deployer act-as it (required by Cloud Run runtime)
DEFAULT_COMPUTE_SA="$GCP_PROJECT_NUMBER-compute@developer.gserviceaccount.com"
echo -e "${BLUE}Binding serviceAccountUser on default runtime compute SA ($DEFAULT_COMPUTE_SA)...${CLEAR}"
gcloud iam service-accounts add-iam-policy-binding "$DEFAULT_COMPUTE_SA" \
    --member="serviceAccount:$DEPLOYER_SA_EMAIL" \
    --role="roles/iam.serviceAccountUser" \
    --quiet >/dev/null

# Grant run.invoker to default Compute Engine SA to enable seamless backend NEG / Load Balancer invocation
echo -e "${BLUE}Binding run.invoker on default Compute Engine SA ($DEFAULT_COMPUTE_SA) at project level...${CLEAR}"
gcloud projects add-iam-policy-binding "$GCP_PROJECT_ID" \
    --member="serviceAccount:$DEFAULT_COMPUTE_SA" \
    --role="roles/run.invoker" \
    --quiet >/dev/null

echo -e "${GREEN}✓ Service Account roles bound successfully!${CLEAR}"

# 6. Workload Identity Pool
echo -e "\n${YELLOW}Step 5: Provisioning Workload Identity Federation Pool...${CLEAR}"
POOL_NAME="github-actions-pool"
if gcloud iam workload-identity-pools describe "$POOL_NAME" --location="global" &>/dev/null; then
    echo -e "${BLUE}Workload Identity Pool '$POOL_NAME' already exists.${CLEAR}"
else
    gcloud iam workload-identity-pools create "$POOL_NAME" \
        --location="global" \
        --display-name="GitHub Actions Pool" \
        --quiet
    echo -e "${GREEN}✓ Workload Identity Pool '$POOL_NAME' created!${CLEAR}"
fi

# 7. Workload Identity Provider (OIDC)
echo -e "\n${YELLOW}Step 6: Configuring OIDC Provider for GitHub Actions...${CLEAR}"
PROVIDER_NAME="github-actions-provider"
if gcloud iam workload-identity-pools providers describe "$PROVIDER_NAME" \
    --location="global" \
    --workload-identity-pool="$POOL_NAME" &>/dev/null; then
    echo -e "${BLUE}Workload Identity Provider '$PROVIDER_NAME' already exists.${CLEAR}"
else
    gcloud iam workload-identity-pools providers create-oidc "$PROVIDER_NAME" \
        --location="global" \
        --workload-identity-pool="$POOL_NAME" \
        --display-name="GitHub Actions Provider" \
        --attribute-mapping="google.subject=assertion.sub,attribute.actor=assertion.actor,attribute.repository=assertion.repository" \
        --attribute-condition="assertion.repository == '$GITHUB_REPO'" \
        --issuer-uri="https://token.actions.githubusercontent.com" \
        --quiet
    echo -e "${GREEN}✓ Workload OIDC Provider '$PROVIDER_NAME' registered!${CLEAR}"
fi

# 8. Grant OIDC Token Access to your GitHub Repo
echo -e "\n${YELLOW}Step 7: Granting OIDC Token Access to your GitHub Repository...${CLEAR}"
gcloud iam service-accounts add-iam-policy-binding "$DEPLOYER_SA_EMAIL" \
    --role="roles/iam.workloadIdentityUser" \
    --member="principalSet://iam.googleapis.com/projects/$GCP_PROJECT_NUMBER/locations/global/workloadIdentityPools/github-actions-pool/attribute.repository/$GITHUB_REPO" \
    --quiet >/dev/null
echo -e "${GREEN}✓ OIDC access granted exclusively to GitHub Repo: $GITHUB_REPO!${CLEAR}"

# 9. Format Output Variables
WIF_PROVIDER_URL="projects/$GCP_PROJECT_NUMBER/locations/global/workloadIdentityPools/github-actions-pool/providers/github-actions-provider"

echo -e "\n${GREEN}==============================================================${CLEAR}"
echo -e "${GREEN}   GCP RESOURCES SECURELY PROVISIONED!                        ${CLEAR}"
echo -e "${GREEN}==============================================================${CLEAR}"
echo -e "\nCopy and configure these settings in your GitHub Repository under:"
echo -e "${YELLOW}Settings -> Environments -> Choose/Create Environment (development, staging, production)${CLEAR}"

echo -e "\n${YELLOW}[1] Create these as ENVIRONMENT SECRETS (Sensitive - masked in logs):${CLEAR}"
echo -e "----------------------------------------------------------------------"
echo -e "${BLUE}GCP_WORKLOAD_IDENTITY_PROVIDER:${CLEAR}  $WIF_PROVIDER_URL"
echo -e "${BLUE}GCP_SERVICE_ACCOUNT:${CLEAR}             $DEPLOYER_SA_EMAIL"
echo -e "${BLUE}GCP_PROJECT_ID:${CLEAR}                  $GCP_PROJECT_ID"
echo -e "----------------------------------------------------------------------"

echo -e "\n${YELLOW}[2] Create these as ENVIRONMENT VARIABLES (Non-sensitive - visible in logs):${CLEAR}"
echo -e "----------------------------------------------------------------------"
echo -e "${BLUE}GCP_REGION:${CLEAR}                      $GCP_REGION"
echo -e "${BLUE}GCP_ARTIFACT_REPO:${CLEAR}               nextjs-app"
echo -e "----------------------------------------------------------------------"

echo -e "\nFor ${GREEN}GCP_SERVICE_NAME${CLEAR} (create as an environment variable per environment):"
echo -e "- ${YELLOW}development${CLEAR} environment:  ${BLUE}nextjs-dev${CLEAR}"
echo -e "- ${YELLOW}staging${CLEAR} environment:      ${BLUE}nextjs-stage${CLEAR}"
echo -e "- ${YELLOW}production${CLEAR} environment:   ${BLUE}nextjs-prod${CLEAR}"
echo -e "\n${BLUE}==============================================================${CLEAR}"
