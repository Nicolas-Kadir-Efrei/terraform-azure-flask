variable "location" {
  description = "Région Azure"
  type        = string
  default     = "Spain Central"
}

variable "project_name" {
  description = "Nom du projet"
  type        = string
  default     = "flaskazuredemo"
}

variable "admin_username" {
  description = "Nom d'utilisateur admin pour la VM"
  type        = string
  default     = "azureuser"
}

variable "vm_size" {
  description = "Taille de la VM"
  type        = string
  default     = "Standard_B1s"
}

variable "app_port" {
  description = "Port de l'application Flask"
  type        = number
  default     = 5000
}

variable "ssh_public_key_path" {
  description = "Chemin vers la clé publique SSH"
  type        = string
}

variable "storage_account_name" {
  description = "Nom du Storage Account (doit être unique globalement, 3-24 caractères, minuscules uniquement)"
  type        = string
}

variable "storage_container_name" {
  description = "Nom du conteneur Blob"
  type        = string
  default     = "appfiles"
}