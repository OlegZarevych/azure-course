# Create a Resource Group
az group create \
  --name myResourceGroup \
  --location eastus

# Create a Simple Ubuntu VM
az vm create \
  --resource-group myResourceGroup \
  --name myVM \
  --image UbuntuLTS \
  --admin-username azureuser \
  --generate-ssh-keys

# Open Port 80 for Web Traffic
az vm open-port \
  --port 80 \
  --resource-group myResourceGroup \
  --name myVM

# Attach a Data Disk to VM
az vm disk attach \
  --resource-group myResourceGroup \
  --vm-name myVM \
  --new \
  --size-gb 32 \
  --name myDataDisk

# Enable Azure AD Login on the VM
az vm identity assign \
  --resource-group myResourceGroup \
  --name myVM

az vm extension set \
  --publisher Microsoft.Azure.ActiveDirectory \
  --name AADLoginForLinux \
  --resource-group myResourceGroup \
  --vm-name myVM

# Create a VM from a Custom cloud-init File
az vm create \
  --resource-group myResourceGroup \
  --name webVM \
  --image UbuntuLTS \
  --custom-data cloud-init.yaml \
  --admin-username azureuser \
  --generate-ssh-keys

# Create a Virtual Machine Scale Set (VMSS)
az vmss create \
  --resource-group myResourceGroup \
  --name myScaleSet \
  --image UbuntuLTS \
  --upgrade-policy-mode automatic \
  --admin-username azureuser \
  --generate-ssh-keys \
  --instance-count 2

# Add a Load Balancer to VMSS
az network lb create \
  --resource-group myResourceGroup \
  --name myLoadBalancer \
  --frontend-ip-name myFrontEnd \
  --backend-pool-name myBackEndPool \
  --public-ip-address myPublicIP

az vmss update \
  --name myScaleSet \
  --resource-group myResourceGroup \
  --set virtualMachineProfile.networkProfile.networkInterfaceConfigurations[0].ipConfigurations[0].loadBalancerBackendAddressPools='[{"id":"/subscriptions/<sub-id>/resourceGroups/myResourceGroup/providers/Microsoft.Network/loadBalancers/myLoadBalancer/backendAddressPools/myBackEndPool"}]'

# Scale VMSS (Manual Scaling)
az vmss scale \
  --resource-group myResourceGroup \
  --name myScaleSet \
  --new-capacity 4

# Stop and release compute resources (keep disks)
az vm deallocate \
  --resource-group myResourceGroup \
  --name myVM

# Delete everything (careful!)
az group delete \
  --name myResourceGroup \
  --yes --no-wait


# List all VMs
az vm list -o table

# Show VM public IP
az vm show -d -g myResourceGroup -n myVM --query publicIps -o tsv

# List VM sizes in a region 
az vm list-sizes --location eastus -o table

# Show VMSS instances       
az vmss list-instances -g myResourceGroup -n myScaleSet -o table  
