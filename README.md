# Déploiement Automatisé d'une Infrastructure Cloud avec Terraform - Azure Flask

Ce projet démontre le déploiement automatisé d'une infrastructure cloud complète sur Microsoft Azure en utilisant Terraform. Il déploie une application web Flask sur une machine virtuelle Ubuntu avec un stockage Blob Azure intégré.

## 🏗️ Architecture du Projet

### Infrastructure Déployée
- **Machine Virtuelle** : Ubuntu 22.04 LTS sur Azure
- **Stockage Cloud** : Azure Blob Storage pour les fichiers statiques
- **Réseau** : Virtual Network avec subnet et groupe de sécurité réseau
- **Application** : Flask avec API CRUD pour la gestion des fichiers

### Composants Terraform
```
terraform-azure-flask/
├── main.tf              # Ressources principales Azure
├── variables.tf         # Variables configurables
├── outputs.tf           # Sorties du déploiement
├── provider.tf          # Configuration du provider Azure
├── terraform.tfvars     # Valeurs des variables
├── cloud-init.yaml      # Script d'initialisation de la VM
├── app/                 # Code de l'application Flask
│   ├── bloc.py         # Script de test Azure Blob
│   └── requirement.txt # Dépendances Python
└── README.md           # Ce fichier
```

## 🚀 Fonctionnalités

### Infrastructure
- ✅ Création automatique d'une VM Ubuntu
- ✅ Configuration réseau sécurisée (VNet, Subnet, NSG)
- ✅ IP publique pour accès externe
- ✅ Stockage Blob Azure avec permissions appropriées
- ✅ Authentification par clé SSH

### Application Flask
- ✅ API REST complète pour la gestion de fichiers
- ✅ Upload de fichiers vers Azure Blob Storage
- ✅ Listage des fichiers stockés
- ✅ Téléchargement d'informations sur les fichiers
- ✅ Suppression de fichiers
- ✅ Authentification Azure via Managed Identity

## 📋 Prérequis

### Outils Requis
- [Terraform](https://www.terraform.io/downloads.html) >= 1.3.0
- [Azure CLI](https://docs.microsoft.com/en-us/cli/azure/install-azure-cli)
- Clé SSH générée (`ssh-keygen -t rsa -b 4096`)

### Configuration Azure
```bash
# Connexion à Azure
az login

# Vérifier l'abonnement actif
az account show

# (Optionnel) Changer d'abonnement
az account set --subscription "votre-subscription-id"
```

## 🛠️ Installation et Déploiement

### Étape 1 : Cloner le Projet
```bash
git clone <url-du-repo>
cd terraform-azure-flask
```

### Étape 2 : Configurer les Variables
Modifiez le fichier `terraform.tfvars` selon vos besoins :

```hcl
location = "Spain Central"
project_name = "flaskazuredemo"
admin_username = "azureuser"
vm_size = "Standard_B2ls_v2"
app_port = 5000
ssh_public_key_path = "~/.ssh/id_rsa.pub"
storage_account_name = "flaskazuredemo2026abc"  # Doit être unique globalement
storage_container_name = "appfiles"
```

### Étape 3 : Déployer l'Infrastructure
```bash
# Initialiser Terraform
terraform init

# Planifier le déploiement
terraform plan

# Appliquer les changements
terraform apply
```

### Étape 4 : Récupérer les Informations de Déploiement
```bash
# Afficher les outputs
terraform output

# Exemple de sortie :
# app_url = "http://20.123.45.67:5000"
# vm_public_ip = "20.123.45.67"
# storage_account_name = "flaskazuredemo2026abc"
```

## 🧪 Tests et Utilisation

### Accès à l'Application
Une fois le déploiement terminé, l'application Flask sera accessible via l'URL fournie dans les outputs.

```bash
# URL de base de l'application
curl http://<VM_PUBLIC_IP>:5000/

# Réponse attendue :
{
  "message": "Flask app deployed on Azure with Terraform",
  "storage_account": "flaskazuredemo2026abc",
  "container": "appfiles"
}
```

### API Endpoints Disponibles

#### 1. Page d'Accueil
```bash
GET http://<VM_PUBLIC_IP>:5000/
```

#### 2. Upload de Fichier
```bash
curl -X POST -F "file=@monimage.jpg" http://<VM_PUBLIC_IP>:5000/upload
```

#### 3. Lister les Fichiers
```bash
curl http://<VM_PUBLIC_IP>:5000/files
```

#### 4. Informations sur un Fichier
```bash
curl http://<VM_PUBLIC_IP>:5000/download/monimage.jpg
```

#### 5. Supprimer un Fichier
```bash
curl -X DELETE http://<VM_PUBLIC_IP>:5000/delete/monimage.jpg
```

### Connexion SSH à la VM
```bash
ssh azureuser@<VM_PUBLIC_IP>

# Vérifier le statut de l'application
sudo systemctl status flaskapp

# Voir les logs de l'application
sudo journalctl -u flaskapp -f
```

## 🔧 Configuration Avancée

### Variables Personnalisables

| Variable | Description | Valeur par Défaut |
|----------|-------------|-------------------|
| `location` | Région Azure | "Spain Central" |
| `project_name` | Nom du projet | "flaskazuredemo" |
| `admin_username` | Utilisateur admin VM | "azureuser" |
| `vm_size` | Taille de la VM | "Standard_B2ls_v2" |
| `app_port` | Port de l'application | 5000 |
| `ssh_public_key_path` | Chemin clé SSH publique | "~/.ssh/id_rsa.pub" |
| `storage_account_name` | Nom du Storage Account | À définir (unique) |
| `storage_container_name` | Nom du conteneur | "appfiles" |

### Sécurité
- **Authentification** : Clé SSH uniquement (pas de mot de passe)
- **Réseau** : Groupe de sécurité limitant l'accès aux ports 22 (SSH) et 5000 (Flask)
- **Stockage** : Conteneur privé avec accès via Managed Identity
- **Permissions** : VM avec rôle "Storage Blob Data Contributor"

## 🔍 Dépannage

### Problèmes Courants

#### 1. Erreur de Nom de Storage Account
```
Error: storage account name must be unique
```
**Solution** : Modifier `storage_account_name` dans `terraform.tfvars` avec un nom unique.

#### 2. Application Flask Non Accessible
```bash
# Vérifier le statut du service
ssh azureuser@<VM_IP>
sudo systemctl status flaskapp

# Redémarrer si nécessaire
sudo systemctl restart flaskapp
```

#### 3. Erreur de Clé SSH
```
Error: Invalid SSH key
```
**Solution** : Vérifier le chemin vers la clé publique SSH dans `terraform.tfvars`.

### Logs et Monitoring
```bash
# Logs de l'application Flask
sudo journalctl -u flaskapp -f

# Logs d'initialisation de la VM
sudo cat /var/log/cloud-init-output.log

# Vérifier les processus Python
ps aux | grep python
```

## 🧹 Nettoyage

### Supprimer l'Infrastructure
```bash
# Supprimer toutes les ressources créées
terraform destroy

# Confirmer la suppression en tapant 'yes'
```

**⚠️ Attention** : Cette commande supprime définitivement toutes les ressources et données.

## 📊 Coûts Estimés

### Ressources Azure (estimation mensuelle)
- **VM Standard_B2ls_v2** : ~30-40€/mois
- **Storage Account (LRS)** : ~0.02€/GB/mois
- **IP Publique Statique** : ~3€/mois
- **Bande Passante** : Variable selon l'usage

**Total estimé** : ~35-45€/mois (hors trafic réseau)

## 🔄 Évolutions Possibles

### Améliorations Techniques
- [ ] Ajout d'un Load Balancer Azure
- [ ] Mise en place d'un Azure Database (PostgreSQL/MySQL)
- [ ] Configuration HTTPS avec certificat SSL
- [ ] Monitoring avec Azure Monitor
- [ ] Sauvegarde automatique des données
- [ ] Déploiement multi-région

### Fonctionnalités Application
- [ ] Interface web pour l'upload de fichiers
- [ ] Authentification utilisateur
- [ ] Gestion des permissions par utilisateur
- [ ] API de métadonnées des fichiers
- [ ] Compression automatique des images

## 📚 Ressources Utiles

### Documentation
- [Terraform Azure Provider](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)
- [Azure Virtual Machines](https://docs.microsoft.com/en-us/azure/virtual-machines/)
- [Azure Blob Storage](https://docs.microsoft.com/en-us/azure/storage/blobs/)
- [Flask Documentation](https://flask.palletsprojects.com/)

### Commandes Utiles
```bash
# Terraform
terraform fmt          # Formater les fichiers .tf
terraform validate     # Valider la configuration
terraform show         # Afficher l'état actuel
terraform refresh      # Actualiser l'état

# Azure CLI
az vm list             # Lister les VMs
az storage account list # Lister les comptes de stockage
az group list          # Lister les groupes de ressources
```

## 👥 Contribution

Ce projet a été développé dans le cadre d'un exercice académique sur l'automatisation d'infrastructure cloud avec Terraform.

### Structure du Code
- **Infrastructure as Code** : Terraform pour la gestion des ressources Azure
- **Configuration Management** : Cloud-init pour l'initialisation de la VM
- **Application** : Flask avec intégration Azure SDK
- **Sécurité** : Managed Identity et groupes de sécurité réseau

---

**Auteur** : Projet DevOps - Déploiement Infrastructure Cloud  
**Date** : Mars 2026  
**Version** : 1.0
