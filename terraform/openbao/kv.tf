resource "vault_mount" "kv" {
  path        = "secret"
  type        = "kv"
  options     = { version = "2" }
  description = "Static application and superuser credentials"
}

resource "vault_kv_secret_v2" "grafana_admin" {
  mount = vault_mount.kv.path
  name  = "grafana/admin"
  data_json_wo = jsonencode({
    admin-user     = "admin"
    admin-password = var.grafana_admin_password
  })
  data_json_wo_version = var.secrets_wo_version
}

resource "vault_kv_secret_v2" "seaweedfs_admin" {
  mount = vault_mount.kv.path
  name  = "seaweedfs/admin"
  data_json_wo = jsonencode({
    admin-user     = "admin"
    admin-password = var.seaweedfs_admin_password
  })
  data_json_wo_version = var.secrets_wo_version
}

ephemeral "random_password" "zot_push" {
  length  = 32
  special = false
}

resource "vault_kv_secret_v2" "zot_push" {
  mount = vault_mount.kv.path
  name  = "zot-push"
  data_json_wo = jsonencode({
    username = "tekton-builder"
    password = ephemeral.random_password.zot_push.result
    htpasswd = "tekton-builder:${ephemeral.random_password.zot_push.bcrypt_hash}"
  })
  data_json_wo_version = 1
}

ephemeral "random_password" "prefect" {
  length  = 32
  special = false
}

resource "vault_kv_secret_v2" "prefect_auth" {
  mount = vault_mount.kv.path
  name  = "prefect/auth"
  data_json_wo = jsonencode({
    auth-string = "admin:${ephemeral.random_password.prefect.result}"
  })
  data_json_wo_version = 1
}

ephemeral "random_password" "mlflow_admin" {
  length  = 32
  special = false
}

ephemeral "random_password" "mlflow_session_key" {
  length  = 32
  special = false
}

resource "vault_kv_secret_v2" "mlflow_admin" {
  mount = vault_mount.kv.path
  name  = "mlflow/admin"
  data_json_wo = jsonencode({
    admin-user     = "admin"
    admin-password = ephemeral.random_password.mlflow_admin.result
    session-key    = ephemeral.random_password.mlflow_session_key.result
  })
  data_json_wo_version = 1
}

ephemeral "random_password" "model_reader" {
  length  = 32
  special = false
}

resource "vault_kv_secret_v2" "model_reader" {
  mount = vault_mount.kv.path
  name  = "mlflow/reader"
  data_json_wo = jsonencode({
    password = ephemeral.random_password.model_reader.result
  })
  data_json_wo_version = 1
}

ephemeral "random_password" "trainer" {
  length  = 32
  special = false
}

resource "vault_kv_secret_v2" "trainer" {
  mount = vault_mount.kv.path
  name  = "mlflow/trainer"
  data_json_wo = jsonencode({
    password = ephemeral.random_password.trainer.result
  })
  data_json_wo_version = 1
}
