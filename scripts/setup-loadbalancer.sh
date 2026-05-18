#!/usr/bin/env bash

# =========================================================================================
# Enterprise GCP Cloud Run Global Application Load Balancer & SSL Setup Script
# =========================================================================================
# This script automates the provisioning of a Global External Application Load Balancer
# with Serverless NEGs, Google-managed SSL certificates, and HTTP-to-HTTPS redirects.
# =========================================================================================

set -euo pipefail

# ANSI color codes for premium terminal output
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0;68m' # No Color
CLEAR='\033[0m'

echo -e "${BLUE}======================================================================${CLEAR}"
echo -e "${BLUE}   Enterprise GCP Global Load Balancer & SSL Provisioner              ${CLEAR}"
echo -e "${BLUE}======================================================================${CLEAR}"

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

read -p "Enter Cloud Run service name (e.g. nextjs-dev): " RUN_SERVICE
if [ -z "$RUN_SERVICE" ]; then
    echo -e "${RED}Cloud Run service name cannot be empty.${CLEAR}"
    exit 1
fi

read -p "Enter preferred GCP region [default: asia-south1]: " GCP_REGION
GCP_REGION=${GCP_REGION:-asia-south1}

read -p "Enter custom domain to map (e.g. dev.theashish.space): " CUSTOM_DOMAIN
if [ -z "$CUSTOM_DOMAIN" ]; then
    echo -e "${RED}Custom domain cannot be empty.${CLEAR}"
    exit 1
fi

echo -e "\n${BLUE}Verifying connection and active project details...${CLEAR}"
gcloud config set project "$GCP_PROJECT_ID" --quiet

# Define idempotent naming conventions
IP_NAME="nextjs-ip-$RUN_SERVICE"
NEG_NAME="nextjs-neg-$RUN_SERVICE"
BACKEND_NAME="nextjs-backend-$RUN_SERVICE"
SSL_CERT_NAME="nextjs-cert-$RUN_SERVICE"
URL_MAP_NAME="nextjs-url-map-$RUN_SERVICE"
REDIRECT_MAP_NAME="nextjs-redirect-map-$RUN_SERVICE"
HTTPS_PROXY_NAME="nextjs-https-proxy-$RUN_SERVICE"
HTTP_PROXY_NAME="nextjs-http-proxy-$RUN_SERVICE"
HTTPS_FORWARDING_RULE="nextjs-https-rule-$RUN_SERVICE"
HTTP_FORWARDING_RULE="nextjs-http-rule-$RUN_SERVICE"

# 2. Enable APIs
echo -e "\n${YELLOW}Step 1: Enabling Compute Engine APIs...${CLEAR}"
gcloud services enable compute.googleapis.com --quiet
echo -e "${GREEN}✓ Compute Engine API enabled successfully!${CLEAR}"

# 3. Reserve Static External IP
echo -e "\n${YELLOW}Step 2: Reserving Global Static External IP Address...${CLEAR}"
if gcloud compute addresses describe "$IP_NAME" --global &>/dev/null; then
    echo -e "${BLUE}Static IP '$IP_NAME' already exists.${CLEAR}"
else
    gcloud compute addresses create "$IP_NAME" \
        --global \
        --ip-version=IPV4 \
        --quiet
    echo -e "${GREEN}✓ Global static IP '$IP_NAME' reserved!${CLEAR}"
fi
ALB_IP=$(gcloud compute addresses describe "$IP_NAME" --global --format="value(address)")
echo -e "${GREEN}Reserved IP Address: $ALB_IP${CLEAR}"

# 4. Create Serverless NEG
echo -e "\n${YELLOW}Step 3: Creating Serverless Network Endpoint Group (NEG)...${CLEAR}"
if gcloud compute network-endpoint-groups describe "$NEG_NAME" --region="$GCP_REGION" &>/dev/null; then
    echo -e "${BLUE}Serverless NEG '$NEG_NAME' already exists in $GCP_REGION.${CLEAR}"
else
    gcloud compute network-endpoint-groups create "$NEG_NAME" \
        --region="$GCP_REGION" \
        --network-endpoint-type=serverless \
        --cloud-run-service="$RUN_SERVICE" \
        --quiet
    echo -e "${GREEN}✓ Serverless NEG '$NEG_NAME' created successfully!${CLEAR}"
fi

# 5. Create Backend Service
echo -e "\n${YELLOW}Step 4: Provisioning Backend Service...${CLEAR}"
if gcloud compute backend-services describe "$BACKEND_NAME" --global &>/dev/null; then
    echo -e "${BLUE}Backend Service '$BACKEND_NAME' already exists.${CLEAR}"
else
    gcloud compute backend-services create "$BACKEND_NAME" \
        --global \
        --load-balancing-scheme=EXTERNAL_MANAGED \
        --quiet
    echo -e "${GREEN}✓ Backend Service '$BACKEND_NAME' created!${CLEAR}"
fi

# 6. Attach Serverless NEG Backend
echo -e "\n${YELLOW}Step 5: Attaching Serverless NEG to Backend Service...${CLEAR}"
if gcloud compute backend-services describe "$BACKEND_NAME" --global --format="value(backends)" | grep -q "$NEG_NAME" 2>/dev/null; then
    echo -e "${BLUE}NEG '$NEG_NAME' already attached to Backend Service.${CLEAR}"
else
    gcloud compute backend-services add-backend "$BACKEND_NAME" \
        --global \
        --network-endpoint-group="$NEG_NAME" \
        --network-endpoint-group-region="$GCP_REGION" \
        --quiet
    echo -e "${GREEN}✓ Serverless NEG attached to Backend Service!${CLEAR}"
fi

# 7. Create Google-Managed SSL Certificate
echo -e "\n${YELLOW}Step 6: Creating Google-Managed SSL Certificate...${CLEAR}"
if gcloud compute ssl-certificates describe "$SSL_CERT_NAME" --global &>/dev/null; then
    echo -e "${BLUE}SSL Certificate '$SSL_CERT_NAME' already exists.${CLEAR}"
else
    gcloud compute ssl-certificates create "$SSL_CERT_NAME" \
        --domains="$CUSTOM_DOMAIN" \
        --global \
        --quiet
    echo -e "${GREEN}✓ Google-managed SSL Certificate registered for $CUSTOM_DOMAIN!${CLEAR}"
fi

# 8. Create URL Map
echo -e "\n${YELLOW}Step 7: Creating URL Map (Routing Rules)...${CLEAR}"
if gcloud compute url-maps describe "$URL_MAP_NAME" --global &>/dev/null; then
    echo -e "${BLUE}URL Map '$URL_MAP_NAME' already exists.${CLEAR}"
else
    gcloud compute url-maps create "$URL_MAP_NAME" \
        --default-service="$BACKEND_NAME" \
        --quiet
    echo -e "${GREEN}✓ Main URL Map routing rules configured!${CLEAR}"
fi

# 9. Create Target HTTPS Proxy
echo -e "\n${YELLOW}Step 8: Configuring Target HTTPS Proxy...${CLEAR}"
if gcloud compute target-https-proxies describe "$HTTPS_PROXY_NAME" --global &>/dev/null; then
    echo -e "${BLUE}Target HTTPS Proxy '$HTTPS_PROXY_NAME' already exists.${CLEAR}"
else
    gcloud compute target-https-proxies create "$HTTPS_PROXY_NAME" \
        --url-map="$URL_MAP_NAME" \
        --ssl-certificates="$SSL_CERT_NAME" \
        --quiet
    echo -e "${GREEN}✓ Target HTTPS Proxy created!${CLEAR}"
fi

# 10. Create HTTPS Forwarding Rule (Frontend Port 443)
echo -e "\n${YELLOW}Step 9: Opening HTTPS Frontend on Port 443...${CLEAR}"
if gcloud compute forwarding-rules describe "$HTTPS_FORWARDING_RULE" --global &>/dev/null; then
    echo -e "${BLUE}HTTPS Forwarding Rule '$HTTPS_FORWARDING_RULE' already exists.${CLEAR}"
else
    gcloud compute forwarding-rules create "$HTTPS_FORWARDING_RULE" \
        --global \
        --target-https-proxy="$HTTPS_PROXY_NAME" \
        --ports=443 \
        --address="$IP_NAME" \
        --load-balancing-scheme=EXTERNAL_MANAGED \
        --quiet
    echo -e "${GREEN}✓ HTTPS Forwarding Rule active!${CLEAR}"
fi

# 11. Create HTTP-to-HTTPS Redirect URL Map
echo -e "\n${YELLOW}Step 10: Provisioning HTTP-to-HTTPS Redirector...${CLEAR}"
if gcloud compute url-maps describe "$REDIRECT_MAP_NAME" --global &>/dev/null; then
    echo -e "${BLUE}Redirect URL Map '$REDIRECT_MAP_NAME' already exists.${CLEAR}"
else
    cat <<EOF > redirect-map.yaml
kind: compute#urlMap
name: $REDIRECT_MAP_NAME
defaultUrlRedirect:
  redirectResponseCode: MOVED_PERMANENTLY_DEFAULT
  httpsRedirect: true
EOF
    gcloud compute url-maps import "$REDIRECT_MAP_NAME" \
        --source=redirect-map.yaml \
        --global \
        --quiet
    rm -f redirect-map.yaml
    echo -e "${GREEN}✓ HTTP-to-HTTPS redirect logic defined!${CLEAR}"
fi

# 12. Create Target HTTP Proxy
echo -e "\n${YELLOW}Step 11: Configuring Target HTTP Proxy...${CLEAR}"
if gcloud compute target-http-proxies describe "$HTTP_PROXY_NAME" --global &>/dev/null; then
    echo -e "${BLUE}Target HTTP Proxy '$HTTP_PROXY_NAME' already exists.${CLEAR}"
else
    gcloud compute target-http-proxies create "$HTTP_PROXY_NAME" \
        --url-map="$REDIRECT_MAP_NAME" \
        --quiet
    echo -e "${GREEN}✓ Target HTTP Proxy created!${CLEAR}"
fi

# 13. Create HTTP Forwarding Rule (Frontend Port 80)
echo -e "\n${YELLOW}Step 12: Opening HTTP Redirect Frontend on Port 80...${CLEAR}"
if gcloud compute forwarding-rules describe "$HTTP_FORWARDING_RULE" --global &>/dev/null; then
    echo -e "${BLUE}HTTP Forwarding Rule '$HTTP_FORWARDING_RULE' already exists.${CLEAR}"
else
    gcloud compute forwarding-rules create "$HTTP_FORWARDING_RULE" \
        --global \
        --target-http-proxy="$HTTP_PROXY_NAME" \
        --ports=80 \
        --address="$IP_NAME" \
        --load-balancing-scheme=EXTERNAL_MANAGED \
        --quiet
    echo -e "${GREEN}✓ HTTP Forwarding Rule active!${CLEAR}"
fi

# 14. Add run.invoker to default Compute Engine Service Account
echo -e "\n${YELLOW}Step 13: Granting run.invoker permission on default Compute Engine service account...${CLEAR}"
GCP_PROJECT_NUMBER=$(gcloud projects describe "$GCP_PROJECT_ID" --format="value(projectNumber)")
DEFAULT_COMPUTE_SA="$GCP_PROJECT_NUMBER-compute@developer.gserviceaccount.com"

gcloud projects add-iam-policy-binding "$GCP_PROJECT_ID" \
    --member="serviceAccount:$DEFAULT_COMPUTE_SA" \
    --role="roles/run.invoker" \
    --quiet >/dev/null
echo -e "${GREEN}✓ Allowed Default Compute Engine Service Account ($DEFAULT_COMPUTE_SA) to invoke Cloud Run services!${CLEAR}"

# 15. Summary & Instructions
echo -e "\n${GREEN}======================================================================${CLEAR}"
echo -e "${GREEN}   LOAD BALANCER & SSL PROVISIONED SUCCESSFULLY!                       ${CLEAR}"
echo -e "${GREEN}======================================================================${CLEAR}"
echo -e "\nTo complete domain mapping, configure your Domain DNS settings:"
echo -e "\n1. Create a ${YELLOW}CNAME${CLEAR} or ${YELLOW}A Record${CLEAR} at your DNS provider (e.g. GoDaddy):"
echo -e "   - Type:    ${BLUE}A Record${CLEAR}"
echo -e "   - Name:    ${BLUE}${CUSTOM_DOMAIN}${CLEAR}"
echo -e "   - Value:   ${BLUE}${ALB_IP}${CLEAR}"
echo -e "   - TTL:     ${BLUE}Custom (e.g., 600 seconds)${CLEAR}"

echo -e "\n${YELLOW}⚠️  IMPORTANT SSL NOTICE:${CLEAR}"
echo -e "Google-managed SSL Certificates can take up to ${YELLOW}72 hours${CLEAR} to provision."
echo -e "During validation, visiting ${BLUE}https://${CUSTOM_DOMAIN}${CLEAR} may display SSL warnings."
echo -e "You can track the validation status by running:"
echo -e "   ${GREEN}gcloud compute ssl-certificates describe $SSL_CERT_NAME --global --format=\"get(managed.status)\"${CLEAR}"
echo -e "\n${BLUE}======================================================================${CLEAR}"
