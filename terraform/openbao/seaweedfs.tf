locals {
  seaweedfs_s3_url = "https://seaweedfs-all-in-one.seaweedfs.svc:${var.seaweedfs_s3_port}"
  # Raise this to rotate SeaweedFS's admin key pair
  seaweedfs_admin_key_revision = 1
}

resource "random_id" "seaweedfs_admin_access_key" {
  byte_length = 10
}

ephemeral "random_password" "seaweedfs_admin_secret_key" {
  length  = 40
  special = false
}

# SeaweedFS Admin to create IAM users with the secrets-aws plugin
resource "kubernetes_secret_v1" "seaweedfs_credentials" {
  metadata {
    name      = "seaweedfs-credentials"
    namespace = "seaweedfs"
  }
  data_wo = {
    config = jsonencode({
      identities = [{
        name = "openbao"
        credentials = [{
          accessKey = random_id.seaweedfs_admin_access_key.hex
          secretKey = ephemeral.random_password.seaweedfs_admin_secret_key.result
        }]
        actions = ["Admin", "Read", "Write", "List", "Tagging"]
      }]
    })
  }
  data_wo_revision = local.seaweedfs_admin_key_revision
}

resource "vault_aws_secret_backend" "seaweedfs" {
  path                      = "seaweedfs"
  access_key                = random_id.seaweedfs_admin_access_key.hex
  secret_key_wo             = ephemeral.random_password.seaweedfs_admin_secret_key.result
  secret_key_wo_version     = local.seaweedfs_admin_key_revision
  region                    = "us-east-1"
  iam_endpoint              = local.seaweedfs_s3_url
  sts_endpoint              = local.seaweedfs_s3_url
  default_lease_ttl_seconds = 345600 # 4d
  max_lease_ttl_seconds     = 345600 # 4d
}

resource "vault_aws_secret_backend_role" "barman" {
  backend         = vault_aws_secret_backend.seaweedfs.path
  name            = "barman"
  credential_type = "iam_user"
  policy_document = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["s3:*"]
      Resource = ["arn:aws:s3:::${var.backup_bucket}", "arn:aws:s3:::${var.backup_bucket}/*"]
    }]
  })
}

resource "vault_aws_secret_backend_role" "loki" {
  backend         = vault_aws_secret_backend.seaweedfs.path
  name            = "loki"
  credential_type = "iam_user"
  policy_document = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["s3:*"]
      Resource = ["arn:aws:s3:::${var.loki_bucket}", "arn:aws:s3:::${var.loki_bucket}/*"]
    }]
  })
}

resource "vault_aws_secret_backend_role" "mlflow" {
  backend         = vault_aws_secret_backend.seaweedfs.path
  name            = "mlflow"
  credential_type = "iam_user"
  policy_document = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["s3:*"]
      Resource = ["arn:aws:s3:::${var.mlflow_bucket}", "arn:aws:s3:::${var.mlflow_bucket}/*"]
    }]
  })
}

resource "vault_aws_secret_backend_role" "zot" {
  backend         = vault_aws_secret_backend.seaweedfs.path
  name            = "zot"
  credential_type = "iam_user"
  policy_document = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["s3:*"]
      Resource = ["arn:aws:s3:::${var.zot_bucket}", "arn:aws:s3:::${var.zot_bucket}/*"]
    }]
  })
}
