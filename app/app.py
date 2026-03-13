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
            "delete_file": "/delete/<filename> (DELETE)",
            "health": "/health (GET)"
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
