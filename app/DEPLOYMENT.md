# Flask Backend Deployment Instructions

## Overview
This Flask application provides a REST API for file management with Azure Blob Storage integration. It's designed to be deployed on an Azure VM using Terraform automation.

## Application Structure
```
app/
├── app.py              # Main Flask application
├── requirements.txt    # Python dependencies
├── bloc.py            # Azure Blob Storage test script
└── DEPLOYMENT.md      # This file
```

## Features
- **File Upload**: Upload files to Azure Blob Storage
- **File Listing**: List all files in the storage container
- **File Information**: Get download information for specific files
- **File Deletion**: Delete files from storage
- **Health Check**: Monitor application and storage connectivity

## API Endpoints

### 1. Home / Status
```http
GET /
```
Returns application status and available endpoints.

### 2. Health Check
```http
GET /health
```
Returns application health and Azure Storage connection status.

### 3. Upload File
```http
POST /upload
Content-Type: multipart/form-data

Form data:
- file: [binary file]
```

### 4. List Files
```http
GET /files
```
Returns JSON array of all files in the storage container.

### 5. Get File Information
```http
GET /download/<filename>
```
Returns file information including blob URL.

### 6. Delete File
```http
DELETE /delete/<filename>
```
Deletes the specified file from storage.

## Manual Deployment Steps

### Prerequisites
- Ubuntu 22.04 LTS VM
- Python 3.8+
- Azure CLI (for authentication setup)
- Managed Identity configured on the VM

### Step 1: Prepare Environment
```bash
# Update system
sudo apt update && sudo apt upgrade -y

# Install Python and dependencies
sudo apt install -y python3 python3-pip python3-venv

# Create application directory
sudo mkdir -p /opt/flaskapp
cd /opt/flaskapp
```

### Step 2: Setup Application
```bash
# Create virtual environment
python3 -m venv venv
source venv/bin/activate

# Install dependencies
pip install --upgrade pip
pip install -r requirements.txt
```

### Step 3: Configure Environment Variables
```bash
# Create environment file
sudo tee /opt/flaskapp/.env << EOF
STORAGE_ACCOUNT=your-storage-account-name
CONTAINER_NAME=appfiles
PORT=5000
EOF
```

### Step 4: Create Systemd Service
```bash
# Create service file
sudo tee /etc/systemd/system/flaskapp.service << EOF
[Unit]
Description=Flask Application
After=network.target

[Service]
Type=simple
User=root
WorkingDirectory=/opt/flaskapp
Environment="PATH=/opt/flaskapp/venv/bin"
EnvironmentFile=/opt/flaskapp/.env
ExecStart=/opt/flaskapp/venv/bin/python /opt/flaskapp/app.py
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF
```

### Step 5: Start Service
```bash
# Reload systemd and start service
sudo systemctl daemon-reload
sudo systemctl enable flaskapp
sudo systemctl start flaskapp

# Check status
sudo systemctl status flaskapp
```

## Automated Deployment

### Using Terraform (Recommended)
The application is automatically deployed when using the Terraform configuration in this repository. The `cloud-init.yaml` file handles all deployment steps.

### Using Provisioning Script
```bash
# Make script executable
chmod +x scripts/provision.sh

# Run provisioning script
./scripts/provision.sh
```

### Using Deployment Script
For updates to an existing deployment:
```bash
# Make script executable
chmod +x scripts/deploy.sh

# Run deployment script
./scripts/deploy.sh
```

## Testing the Application

### Local Testing
```bash
# Test basic connectivity
curl http://localhost:5000/

# Test health endpoint
curl http://localhost:5000/health

# Upload a file
curl -X POST -F "file=@test.txt" http://localhost:5000/upload

# List files
curl http://localhost:5000/files

# Get file info
curl http://localhost:5000/download/test.txt

# Delete file
curl -X DELETE http://localhost:5000/delete/test.txt
```

### Remote Testing
Replace `localhost` with your VM's public IP address:
```bash
curl http://YOUR_VM_PUBLIC_IP:5000/
```

## Troubleshooting

### Service Issues
```bash
# Check service status
sudo systemctl status flaskapp

# View logs
sudo journalctl -u flaskapp -f

# Restart service
sudo systemctl restart flaskapp
```

### Azure Storage Issues
```bash
# Test Azure CLI authentication
az account show

# Check VM managed identity
curl -H "Metadata:true" "http://169.254.169.254/metadata/identity/oauth2/token?api-version=2018-02-01&resource=https://storage.azure.com/"
```

### Network Issues
```bash
# Check if port is listening
sudo netstat -tulpn | grep :5000

# Check firewall rules
sudo ufw status

# Test local connectivity
curl -v http://localhost:5000/
```

### Common Error Solutions

#### "Storage not available" Error
- Verify Azure Storage account name in environment variables
- Check VM managed identity permissions
- Ensure storage account exists and is accessible

#### "Permission denied" Errors
- Check file permissions: `sudo chown -R root:root /opt/flaskapp`
- Verify systemd service user configuration

#### Port 5000 Not Accessible
- Check Azure Network Security Group rules
- Verify VM firewall settings: `sudo ufw allow 5000/tcp`

## Security Considerations

### Authentication
- Uses Azure Managed Identity (no stored credentials)
- VM-level authentication for Azure services

### Network Security
- Restrict NSG rules to necessary ports only
- Consider using Azure Application Gateway for HTTPS termination

### File Security
- All uploaded files are stored in private Azure Blob containers
- Implement file type validation for production use

## Performance Optimization

### Production Recommendations
- Use Gunicorn WSGI server instead of Flask development server
- Implement caching for file listings
- Add request rate limiting
- Use Azure CDN for file delivery

### Monitoring
- Enable Azure Monitor for VM metrics
- Set up Application Insights for Flask application monitoring
- Configure log aggregation for centralized logging

## Environment Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `STORAGE_ACCOUNT` | Azure Storage Account name | `flaskazuredemo2026abc` |
| `CONTAINER_NAME` | Blob container name | `appfiles` |
| `PORT` | Application port | `5000` |

## Dependencies

### Python Packages
- `flask==2.3.3` - Web framework
- `azure-identity==1.15.0` - Azure authentication
- `azure-storage-blob==12.19.0` - Azure Blob Storage client
- `werkzeug==2.3.7` - WSGI utilities
- `gunicorn==21.2.0` - WSGI server (production)
- `python-dotenv==1.0.0` - Environment variable management
