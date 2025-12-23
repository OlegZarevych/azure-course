#!/usr/bin/env bash
set -e

# ========= CONFIGURATION ==========
RESOURCE_GROUP="demo-rg"
LOCATION="eastus"
PLAN_NAME="demo-plan"
APP_NAME="demo-app-$RANDOM"
SLOT_NAME="staging"
ZIP_FILE="app.zip"
DOCKER_IMAGE="nginx:latest"

# =================================

echo ">>> 1. Create Resource Group"
az group create -n $RESOURCE_GROUP -l $LOCATION

echo ">>> 2. Create App Service Plan (Linux)"
az appservice plan create \
  --name $PLAN_NAME \
  --resource-group $RESOURCE_GROUP \
  --sku B1 \
  --is-linux

echo ">>> 3. Create Web App (Docker-based)"
az webapp create \
  --resource-group $RESOURCE_GROUP \
  --plan $PLAN_NAME \
  --name $APP_NAME \
  --deployment-container-image-name $DOCKER_IMAGE

echo ">>> 4. Check Web App URL"
APP_URL="https://${APP_NAME}.azurewebsites.net"
echo "Web App URL: $APP_URL"

echo ">>> 5. Update Web App Settings"
az webapp config appsettings set \
  --resource-group $RESOURCE_GROUP \
  --name $APP_NAME \
  --settings ENVIRONMENT=prod LOG_LEVEL=info

echo ">>> 6. Scale App Service Plan (change to S1)"
az appservice plan update \
  --name $PLAN_NAME \
  --resource-group $RESOURCE_GROUP \
  --sku S1


echo ">>> 7. Scale App Service Plan Instances to 2 Workers"
az appservice plan update \
  --name $PLAN_NAME \
  --resource-group $RESOURCE_GROUP \
  --number-of-workers 2

echo ">>> 8. Deploy ZIP to App Service"
# Prepare a simple ZIP if it doesn't exist
if [ ! -f "$ZIP_FILE" ]; then
  echo "<html><body><h1>Hello from ZIP deployment</h1></body></html>" > index.html
  zip -r $ZIP_FILE index.html > /dev/null
fi

az webapp deployment source config-zip \
  --resource-group $RESOURCE_GROUP \
  --name $APP_NAME \
  --src $ZIP_FILE

echo ">>> 9. Create a Staging Slot"
az webapp deployment slot create \
  --name $APP_NAME \
  --resource-group $RESOURCE_GROUP \
  --slot $SLOT_NAME

echo ">>> 10. Deploy different ZIP to Staging Slot"
echo "<html><body><h1>Hello from STAGING slot</h1></body></html>" > index.html
zip -r $ZIP_FILE index.html > /dev/null

az webapp deployment source config-zip \
  --resource-group $RESOURCE_GROUP \
  --name $APP_NAME \
  --slot $SLOT_NAME \
  --src $ZIP_FILE

echo ">>> 11. Swap Traffic Between Production and Staging Slots"
az webapp deployment slot swap \
  --resource-group $RESOURCE_GROUP \
  --name $APP_NAME \
  --slot $SLOT_NAME

echo ">>> 12. Clean up (optional)"
# Uncomment below if you want to delete everything after testing
# az group delete -n $RESOURCE_GROUP --yes --no-wait

echo "✅ Done!"
echo "Production URL: https://${APP_NAME}.azurewebsites.net"
