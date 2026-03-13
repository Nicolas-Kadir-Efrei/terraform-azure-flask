#!/bin/bash

# Provisioning script for Flask application on Ubuntu VM
# This script installs dependencies and sets up the Flask application

set -e  # Exit on any error

echo "=== Starting VM Provisioning ==="
echo "Timestamp: $(date)"

# Update system packages
echo "Updating system packages..."
sudo apt-get update -y
sudo apt-get upgrade -y

# Install required packages
echo "Installing Python and dependencies..."
sudo apt-get install -y \
    python3 \
    python3-pip \
    python3-venv \
    git \
    curl \
    wget \
    unzip \
    nginx \
    supervisor

# Create application directory
echo "Setting up application directory..."
sudo mkdir -p /opt/flaskapp
sudo chown -R $USER:$USER /opt/flaskapp
cd /opt/flaskapp

# Create Python virtual environment
echo "Creating Python virtual environment..."
python3 -m venv venv
source venv/bin/activate

# Upgrade pip
echo "Upgrading pip..."
pip install --upgrade pip

# Create requirements.txt if it doesn't exist
if [ ! -f requirements.txt ]; then
    echo "Creating requirements.txt..."
    cat > requirements.txt << EOF
flask==2.3.3
azure-identity==1.15.0
azure-storage-blob==12.19.0
werkzeug==2.3.7
gunicorn==21.2.0
python-dotenv==1.0.0
EOF
fi

# Install Python dependencies
echo "Installing Python dependencies..."
pip install -r requirements.txt

# Create Flask application if it doesn't exist
if [ ! -f app.py ]; then
    echo "Creating Flask application..."
    cat > app.py << 'EOF'
from flask import Flask, request, jsonify
from azure.identity import DefaultAzureCredential
from azure.storage.blob import BlobServiceClient
from werkzeug.utils import secure_filename
import os
import logging

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = Flask(__name__)

# Azure Storage configuration
STORAGE_ACCOUNT = os.getenv('STORAGE_ACCOUNT', 'flaskazuredemo2026abc')
CONTAINER_NAME = os.getenv('CONTAINER_NAME', 'appfiles')
ACCOUNT_URL = f"https://{STORAGE_ACCOUNT}.blob.core.windows.net"

try:
    credential = DefaultAzureCredential()
    blob_service_client = BlobServiceClient(account_url=ACCOUNT_URL, credential=credential)
    container_client = blob_service_client.get_container_client(CONTAINER_NAME)
    logger.info(f"Connected to Azure Storage: {STORAGE_ACCOUNT}")
except Exception as e:
    logger.error(f"Failed to connect to Azure Storage: {e}")
    blob_service_client = None
    container_client = None

@app.route("/")
def home():
    return jsonify({
        "message": "Flask app deployed on Azure with Terraform",
        "status": "running",
        "storage_account": STORAGE_ACCOUNT,
        "container": CONTAINER_NAME,
        "endpoints": {
            "upload": "/upload (POST)",
            "list_files": "/files (GET)",
            "download_info": "/download/<filename> (GET)",
            "delete_file": "/delete/<filename> (DELETE)"
        }
    })

@app.route("/health")
def health():
    storage_status = "connected" if container_client else "disconnected"
    return jsonify({
        "status": "healthy",
        "storage": storage_status
    })

@app.route("/upload", methods=["POST"])
def upload_file():
    if not container_client:
        return jsonify({"error": "Storage not available"}), 503
        
    if "file" not in request.files:
        return jsonify({"error": "Aucun fichier envoyé"}), 400

    file = request.files["file"]
    if file.filename == "":
        return jsonify({"error": "Nom de fichier vide"}), 400

    try:
        filename = secure_filename(file.filename)
        blob_client = container_client.get_blob_client(filename)
        blob_client.upload_blob(file, overwrite=True)
        
        logger.info(f"File uploaded: {filename}")
        return jsonify({
            "message": "Fichier uploadé avec succès",
            "filename": filename
        })
    except Exception as e:
        logger.error(f"Upload error: {e}")
        return jsonify({"error": str(e)}), 500

@app.route("/files", methods=["GET"])
def list_files():
    if not container_client:
        return jsonify({"error": "Storage not available"}), 503
        
    try:
        files = [blob.name for blob in container_client.list_blobs()]
        return jsonify(files)
    except Exception as e:
        logger.error(f"List files error: {e}")
        return jsonify({"error": str(e)}), 500

@app.route("/download/<filename>", methods=["GET"])
def download_info(filename):
    if not container_client:
        return jsonify({"error": "Storage not available"}), 503
        
    try:
        blob_client = container_client.get_blob_client(filename)
        if not blob_client.exists():
            return jsonify({"error": "Fichier introuvable"}), 404

        blob_url = f"{ACCOUNT_URL}/{CONTAINER_NAME}/{filename}"
        return jsonify({
            "filename": filename,
            "blob_url": blob_url
        })
    except Exception as e:
        logger.error(f"Download info error: {e}")
        return jsonify({"error": str(e)}), 500

@app.route("/delete/<filename>", methods=["DELETE"])
def delete_file(filename):
    if not container_client:
        return jsonify({"error": "Storage not available"}), 503
        
    try:
        blob_client = container_client.get_blob_client(filename)
        blob_client.delete_blob()
        
        logger.info(f"File deleted: {filename}")
        return jsonify({
            "message": "Fichier supprimé avec succès",
            "filename": filename
        })
    except Exception as e:
        logger.error(f"Delete error: {e}")
        return jsonify({"error": str(e)}), 500

if __name__ == "__main__":
    port = int(os.getenv('PORT', 5000))
    app.run(host="0.0.0.0", port=port, debug=False)
EOF
fi

# Create systemd service file
echo "Creating systemd service..."
sudo tee /etc/systemd/system/flaskapp.service > /dev/null << EOF
[Unit]
Description=Flask Application
After=network.target

[Service]
Type=simple
User=root
WorkingDirectory=/opt/flaskapp
Environment="PATH=/opt/flaskapp/venv/bin"
Environment="STORAGE_ACCOUNT=\${STORAGE_ACCOUNT}"
Environment="CONTAINER_NAME=\${CONTAINER_NAME}"
Environment="PORT=5000"
ExecStart=/opt/flaskapp/venv/bin/python /opt/flaskapp/app.py
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

# Create environment file for systemd service
echo "Creating environment configuration..."
sudo tee /opt/flaskapp/.env > /dev/null << EOF
STORAGE_ACCOUNT=flaskazuredemo2026abc
CONTAINER_NAME=appfiles
PORT=5000
EOF

# Set proper permissions
echo "Setting permissions..."
sudo chown -R root:root /opt/flaskapp
sudo chmod +x /opt/flaskapp/app.py

# Reload systemd and enable service
echo "Configuring systemd service..."
sudo systemctl daemon-reload
sudo systemctl enable flaskapp

# Start the service
echo "Starting Flask application..."
sudo systemctl start flaskapp

# Check service status
echo "Checking service status..."
sudo systemctl status flaskapp --no-pager

# Configure firewall (if ufw is installed)
if command -v ufw &> /dev/null; then
    echo "Configuring firewall..."
    sudo ufw allow 22/tcp
    sudo ufw allow 5000/tcp
    echo "Firewall rules added for SSH (22) and Flask (5000)"
fi

echo "=== Provisioning Complete ==="
echo "Flask application should be running on port 5000"
echo "Check status with: sudo systemctl status flaskapp"
echo "View logs with: sudo journalctl -u flaskapp -f"
echo "Application URL: http://$(curl -s ifconfig.me):5000"
