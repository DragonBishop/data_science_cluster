variable "internal_domain" {
  type        = string
  description = "Domain for Gateway certificates (cluster-config INTERNAL_DOMAIN)."
}

variable "spiffe_trust_domain" {
  type        = string
  description = "SPIRE trust domain (cluster-config SPIFFE_TRUST_DOMAIN)."
}

variable "postgres_superuser_password" {
  type      = string
  sensitive = true
}

variable "grafana_admin_password" {
  type        = string
  sensitive   = true
  ephemeral   = true
  description = "Grafana's admin password, typed at the bootstrap prompt."
}

variable "prefect_admin_password" {
  type        = string
  sensitive   = true
  ephemeral   = true
  description = "Prefect's admin password, typed at the bootstrap prompt."
}

variable "seaweedfs_admin_password" {
  type        = string
  sensitive   = true
  ephemeral   = true
  description = "The SeaweedFS admin UI's password, typed at the bootstrap prompt."
}

variable "secrets_wo_version" {
  type        = number
  description = "Version for the write-only passwords typed at the bootstrap prompts. Bumps when one of them changes."
}

variable "seaweedfs_s3_port" {
  type        = number
  description = "SeaweedFS S3 and IAM port (cluster-config SEAWEEDFS_S3_PORT)."
}

variable "backup_bucket" {
  type        = string
  description = "Bucket Barman's S3 logins are scoped to (cluster-config CNPG_BACKUP_BUCKET)."
}

variable "loki_bucket" {
  type        = string
  description = "Bucket Loki's S3 logins are scoped to (cluster-config LOKI_BUCKET)."
}

variable "mlflow_bucket" {
  type        = string
  description = "Bucket MLflow's S3 logins are scoped to (cluster-config MLFLOW_BUCKET)."
}

variable "zot_bucket" {
  type        = string
  description = "Bucket Zot's S3 logins are scoped to (cluster-config ZOT_BUCKET)."
}
