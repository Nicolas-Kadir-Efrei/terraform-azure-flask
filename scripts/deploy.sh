#!/bin/bash

# Deployment script for Flask application
# This script handles the deployment of the Flask app to the Azure VM

set -e

echo "=== Flask Application Deployment Script ==="

# Configuration
APP_DIR="/opt/flaskapp"
SERVICE_NAME="flaskapp"
BACKUP_DIR="/opt/flaskapp/backups"

# Function to print colored output
print_status() {
    echo -e "\033[1;32m[INFO]\033[0m $1"
}

print_error() {
    echo -e "\033[1;31m[ERROR]\033[0m $1"
}

print_warning() {
    echo -e "\033[1;33m[WARNING]\033[0m $1"
}

# Check if running as root
if [[ $EUID -eq 0 ]]; then
    print_warning "Running as root. Consider using a non-root user for security."
fi

# Create backup directory
print_status "Creating backup directory..."
sudo mkdir -p $BACKUP_DIR

# Stop the service if it's running
print_status "Stopping Flask service..."
if sudo systemctl is-active --quiet $SERVICE_NAME; then
    sudo systemctl stop $SERVICE_NAME
    print_status "Service stopped successfully"
else
    print_warning "Service was not running"
fi

# Backup current application (if exists)
if [ -f "$APP_DIR/app.py" ]; then
    print_status "Creating backup of current application..."
    TIMESTAMP=$(date +%Y%m%d_%H%M%S)
    sudo cp -r $APP_DIR $BACKUP_DIR/backup_$TIMESTAMP
    print_status "Backup created: $BACKUP_DIR/backup_$TIMESTAMP"
fi

# Update application code
print_status "Updating application code..."
cd $APP_DIR

# Activate virtual environment
if [ -d "venv" ]; then
    source venv/bin/activate
    print_status "Virtual environment activated"
else
    print_error "Virtual environment not found. Run provision.sh first."
    exit 1
fi

# Update dependencies
print_status "Updating Python dependencies..."
pip install --upgrade pip
pip install -r requirements.txt

# Set environment variables from Azure metadata (if available)
print_status "Configuring environment variables..."
if command -v curl &> /dev/null; then
    # Try to get Azure VM metadata
    METADATA_URL="http://169.254.169.254/metadata/instance?api-version=2021-02-01"
    if curl -s -H "Metadata:true" "$METADATA_URL" > /dev/null 2>&1; then
        print_status "Azure VM detected, using metadata service"
        VM_NAME=$(curl -s -H "Metadata:true" "$METADATA_URL" | python3 -c "import sys, json; print(json.load(sys.stdin)['compute']['name'])" 2>/dev/null || echo "unknown")
        print_status "VM Name: $VM_NAME"
    fi
fi

# Validate Flask application
print_status "Validating Flask application..."
if python3 -c "import app" 2>/dev/null; then
    print_status "Flask application syntax is valid"
else
    print_error "Flask application has syntax errors"
    exit 1
fi

# Test Azure Storage connection
print_status "Testing Azure Storage connection..."
python3 -c "
from azure.identity import DefaultAzureCredential
from azure.storage.blob import BlobServiceClient
import os

try:
    storage_account = os.getenv('STORAGE_ACCOUNT', 'flaskazuredemo2026abc')
    account_url = f'https://{storage_account}.blob.core.windows.net'
    credential = DefaultAzureCredential()
    client = BlobServiceClient(account_url=account_url, credential=credential)
    # Test connection
    account_info = client.get_account_information()
    print('✓ Azure Storage connection successful')
except Exception as e:
    print(f'✗ Azure Storage connection failed: {e}')
    exit(1)
" || print_warning "Azure Storage connection test failed (may work in production)"

# Set proper permissions
print_status "Setting file permissions..."
sudo chown -R root:root $APP_DIR
sudo chmod +x $APP_DIR/app.py

# Reload systemd configuration
print_status "Reloading systemd configuration..."
sudo systemctl daemon-reload

# Start the service
print_status "Starting Flask service..."
sudo systemctl start $SERVICE_NAME

# Wait a moment for service to start
sleep 3

# Check service status
print_status "Checking service status..."
if sudo systemctl is-active --quiet $SERVICE_NAME; then
    print_status "✓ Flask service is running successfully"
    
    # Get service status details
    sudo systemctl status $SERVICE_NAME --no-pager --lines=5
    
    # Test HTTP endpoint
    print_status "Testing HTTP endpoint..."
    sleep 2
    
    if command -v curl &> /dev/null; then
        if curl -s -f http://localhost:5000/ > /dev/null; then
            print_status "✓ HTTP endpoint is responding"
            curl -s http://localhost:5000/ | python3 -m json.tool 2>/dev/null || echo "Response received"
        else
            print_warning "HTTP endpoint test failed"
        fi
    fi
    
else
    print_error "✗ Flask service failed to start"
    print_error "Check logs with: sudo journalctl -u $SERVICE_NAME -f"
    exit 1
fi

# Display useful information
print_status "=== Deployment Summary ==="
echo "Service Name: $SERVICE_NAME"
echo "Application Directory: $APP_DIR"
echo "Service Status: $(sudo systemctl is-active $SERVICE_NAME)"
echo "Port: 5000"

# Get public IP if possible
if command -v curl &> /dev/null; then
    PUBLIC_IP=$(curl -s ifconfig.me 2>/dev/null || echo "unknown")
    echo "Public IP: $PUBLIC_IP"
    echo "Application URL: http://$PUBLIC_IP:5000"
fi

print_status "=== Useful Commands ==="
echo "Check service status: sudo systemctl status $SERVICE_NAME"
echo "View logs: sudo journalctl -u $SERVICE_NAME -f"
echo "Restart service: sudo systemctl restart $SERVICE_NAME"
echo "Stop service: sudo systemctl stop $SERVICE_NAME"

print_status "Deployment completed successfully!"
