import os, uuid
from azure.storage.blob import BlobServiceClient, BlobClient, ContainerClient
from azure.identity import DefaultAzureCredential

# Example script for Azure Blob Storage operations
# This script demonstrates how to connect to Azure Blob Storage using Managed Identity

# Configuration - use environment variables or Azure Managed Identity
account_name = os.getenv('STORAGE_ACCOUNT', 'your-storage-account-name')
account_url = f"https://{account_name}.blob.core.windows.net"

# Use Azure Managed Identity (recommended for production)
credential = DefaultAzureCredential()

# Create the BlobServiceClient object
blob_service_client = BlobServiceClient(account_url, credential=credential)

# Example usage
print("\nTesting Azure Blob Storage connection...")
try:
    # Test connection by getting account information
    account_info = blob_service_client.get_account_information()
    print(f"✓ Successfully connected to storage account: {account_name}")
    
    # Example: Upload a file
    container_name = "documents"
    blob_name = "test_file.txt"
    
    # Create container if it doesn't exist
    try:
        container_client = blob_service_client.get_container_client(container_name)
        container_client.create_container()
        print(f"✓ Container '{container_name}' created")
    except Exception as e:
        if "ContainerAlreadyExists" in str(e):
            print(f"✓ Container '{container_name}' already exists")
        else:
            print(f"✗ Error creating container: {e}")
    
    # Upload example (uncomment to use)
    # blob_client = blob_service_client.get_blob_client(container=container_name, blob=blob_name)
    # with open(file="./example_file.txt", mode="rb") as data:
    #     blob_client.upload_blob(data, overwrite=True)
    #     print(f"✓ File uploaded: {blob_name}")
    
except Exception as e:
    print(f"✗ Connection failed: {e}")
    print("Make sure you have:")
    print("1. Azure CLI logged in (az login)")
    print("2. Proper permissions on the storage account")
    print("3. Correct storage account name in environment variables")
