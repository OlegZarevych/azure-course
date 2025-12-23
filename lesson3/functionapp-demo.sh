#!/usr/bin/env bash
set -e

# ========= CONFIGURATION ==========
RESOURCE_GROUP="func-demo-rg"
LOCATION="eastus"
STORAGE_NAME="funcstor$RANDOM"
PLAN_NAME="func-plan"
FUNCTION_APP="demo-func-$RANDOM"
SLOT_NAME="staging"
ZIP_FILE="function.zip"
DOCKER_IMAGE="mcr.microsoft.com/azure-functions/python:4-python3.11-appservice"
RUNTIME="python"
RUNTIME_VERSION="3.11"
# =================================

echo ">>> 1. Create Resource Group"
az group create -n $RESOURCE_GROUP -l $LOCATION

echo ">>> 2. Create Storage Account"
az storage account create \
  -n $STORAGE_NAME \
  -g $RESOURCE_GROUP \
  -l $LOCATION \
  --sku Standard_LRS

echo ">>> 3. Create a Function App Plan (Consumption)"
az functionapp plan create \
  -g $RESOURCE_GROUP \
  -n $PLAN_NAME \
  --location $LOCATION \
  --sku Y1 \
  --is-linux

echo ">>> 4. Create Function App"
az functionapp create \
  -g $RESOURCE_GROUP \
  -p $PLAN_NAME \
  -n $FUNCTION_APP \
  -s $STORAGE_NAME \
  --runtime $RUNTIME \
  --runtime-version $RUNTIME_VERSION \
  --functions-version 4 \
  --os-type Linux

echo ">>> 5. Prepare ZIP deployment (simple HTTP trigger)"
mkdir -p app && cd app
cat > __init__.py <<EOF
import azure.functions as func

def main(req: func.HttpRequest) -> func.HttpResponse:
    name = req.params.get('name')
    return func.HttpResponse(f"Hello, {name or 'World'} from Azure Function!")
EOF

cat > function.json <<EOF
{
  "scriptFile": "__init__.py",
  "bindings": [
    {
      "authLevel": "anonymous",
      "type": "httpTrigger",
      "direction": "in",
      "name": "req",
      "methods": ["get"]
    },
    {
      "type": "http",
      "direction": "out",
      "name": "$return"
    }
  ]
}
EOF
zip -r ../$ZIP_FILE * > /dev/null
cd ..

echo ">>> 6. Deploy ZIP to Function App"
az functionapp deployment source config-zip \
  -g $RESOURCE_GROUP \
  -n $FUNCTION_APP \
  --src $ZIP_FILE

echo ">>> 7. (Optional) Deploy Docker-based Function App"
# Example: For custom image, switch plan to Premium or Dedicated
# az functionapp create \
#   -g $RESOURCE_GROUP \
#   -p $PLAN_NAME \
#   -n $FUNCTION_APP \
#   -s $STORAGE_NAME \
#   --deployment-container-image-name $DOCKER_IMAGE \
#   --functions-version 4 \
#   --os-type Linux

echo ">>> 8. Scale Function App Plan to Premium SKU (P1v2)"
az functionapp plan update \
  -g $RESOURCE_GROUP \
  -n $PLAN_NAME \
  --sku P1v2

echo ">>> 9. Add Configuration Settings"
az functionapp config appsettings set \
  -g $RESOURCE_GROUP \
  -n $FUNCTION_APP \
  --settings ENVIRONMENT=dev LOG_LEVEL=debug

echo ">>> 10. Create a Staging Slot"
az functionapp deployment slot create \
  -g $RESOURCE_GROUP \
  -n $FUNCTION_APP \
  --slot $SLOT_NAME

echo ">>> 11. Deploy new ZIP to Staging Slot"
echo "Updating ZIP with staging message..."
echo "Hello from STAGING slot!" > app/__init__.py
zip -r $ZIP_FILE app/* > /dev/null

az functionapp deployment source config-zip \
  -g $RESOURCE_GROUP \
  -n $FUNCTION_APP \
  --slot $SLOT_NAME \
  --src $ZIP_FILE

echo ">>> 12. Swap Slots (staging -> production)"
az functionapp deployment slot swap \
  -g $RESOURCE_GROUP \
  -n $FUNCTION_APP \
  --slot $SLOT_NAME

echo ">>> 13. Get Function URL"
FUNC_URL=$(az functionapp function show \
  -g $RESOURCE_GROUP \
  -n $FUNCTION_APP \
  --function-name HttpTrigger1 \
  --query "invokeUrlTemplate" -o tsv 2>/dev/null || echo "Use portal to get Function URL")
echo "Function URL: $FUNC_URL"

echo ">>> 14. (Optional) Delete Resource Group after test"
# az group delete -n $RESOURCE_GROUP --yes --no-wait

echo "✅ Done! Function App deployed: https://$FUNCTION_APP.azurewebsites.net"
