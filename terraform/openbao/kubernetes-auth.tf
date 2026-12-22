resource "vault_auth_backend" "kubernetes" {
  type = "kubernetes"
}

resource "vault_kubernetes_auth_backend_config" "config" {
  backend         = vault_auth_backend.kubernetes.path
  kubernetes_host = "https://kubernetes.default.svc"
}

resource "vault_policy" "databases" {
  name = "databases-policy"

  policy = <<EOT
path "database/creds/ds-app-role" { capabilities = ["read"] }
EOT
}

resource "vault_kubernetes_auth_backend_role" "databases" {
  backend                          = vault_auth_backend.kubernetes.path
  role_name                        = "databases-role"
  bound_service_account_names      = ["databases-openbao-auth"]
  bound_service_account_namespaces = ["databases"]
  audience                         = "openbao"
  token_policies                   = [vault_policy.databases.name]
  token_ttl                        = 86400 # 24h
}

resource "vault_policy" "cert_manager_pki" {
  name   = "cert-manager-pki-policy"
  policy = <<EOT
path "pki_int/sign/internal-server" { capabilities = ["update"] }
EOT
}

resource "vault_kubernetes_auth_backend_role" "cert_manager" {
  backend                          = vault_auth_backend.kubernetes.path
  role_name                        = "cert-manager-pki-role"
  bound_service_account_names      = ["cert-manager"]
  bound_service_account_namespaces = ["cert-manager"]
  audience                         = "vault://openbao-pki-issuer"
  token_policies                   = [vault_policy.cert_manager_pki.name]
  token_ttl                        = 3600
}

resource "vault_policy" "spire_server" {
  name   = "spire-server-policy"
  policy = <<EOT
path "pki/root/sign-intermediate" { capabilities = ["update"] }
EOT
}

resource "vault_kubernetes_auth_backend_role" "spire_server" {
  backend                          = vault_auth_backend.kubernetes.path
  role_name                        = "spire-server-role"
  bound_service_account_names      = ["spire-server"]
  bound_service_account_namespaces = ["spire"]
  audience                         = "openbao"
  token_policies                   = [vault_policy.spire_server.name]
  token_ttl                        = 3600
}

resource "vault_policy" "barman_s3" {
  name   = "barman-s3-policy"
  policy = <<EOT
path "seaweedfs/creds/barman" { capabilities = ["read"] }
EOT
}

resource "vault_kubernetes_auth_backend_role" "barman_s3" {
  backend                          = vault_auth_backend.kubernetes.path
  role_name                        = "barman-s3-role"
  bound_service_account_names      = ["barman-s3-credentials"]
  bound_service_account_namespaces = ["databases"]
  audience                         = "openbao"
  token_policies                   = [vault_policy.barman_s3.name]
  token_ttl                        = vault_aws_secret_backend.seaweedfs.default_lease_ttl_seconds
  token_max_ttl                    = vault_aws_secret_backend.seaweedfs.max_lease_ttl_seconds
}

resource "vault_policy" "grafana" {
  name   = "grafana-policy"
  policy = <<EOT
path "database/creds/grafana-app-role" { capabilities = ["read"] }
path "secret/data/grafana/admin" { capabilities = ["read"] }
EOT
}

resource "vault_kubernetes_auth_backend_role" "grafana" {
  backend                          = vault_auth_backend.kubernetes.path
  role_name                        = "grafana-role"
  bound_service_account_names      = ["grafana"]
  bound_service_account_namespaces = ["observability"]
  audience                         = "openbao"
  token_policies                   = [vault_policy.grafana.name]
  token_ttl                        = vault_database_secret_backend_role.grafana_app_role.default_ttl
  token_max_ttl                    = vault_database_secret_backend_role.grafana_app_role.max_ttl
}

resource "vault_policy" "seaweedfs_admin" {
  name   = "seaweedfs-admin-policy"
  policy = <<EOT
path "secret/data/seaweedfs/admin" { capabilities = ["read"] }
EOT
}

resource "vault_kubernetes_auth_backend_role" "seaweedfs_admin" {
  backend                          = vault_auth_backend.kubernetes.path
  role_name                        = "seaweedfs-admin-role"
  bound_service_account_names      = ["seaweedfs-admin"]
  bound_service_account_namespaces = ["seaweedfs"]
  audience                         = "openbao"
  token_policies                   = [vault_policy.seaweedfs_admin.name]
  token_ttl                        = 3600
}

resource "vault_policy" "loki_s3" {
  name   = "loki-s3-policy"
  policy = <<EOT
path "seaweedfs/creds/loki" { capabilities = ["read"] }
EOT
}

resource "vault_kubernetes_auth_backend_role" "loki_s3" {
  backend                          = vault_auth_backend.kubernetes.path
  role_name                        = "loki-s3-role"
  bound_service_account_names      = ["loki"]
  bound_service_account_namespaces = ["observability"]
  audience                         = "openbao"
  token_policies                   = [vault_policy.loki_s3.name]
  token_ttl                        = vault_aws_secret_backend.seaweedfs.default_lease_ttl_seconds
  token_max_ttl                    = vault_aws_secret_backend.seaweedfs.max_lease_ttl_seconds
}

resource "vault_policy" "desktop_issuer" {
  name   = "desktop-issuer-policy"
  policy = <<EOT
path "pki_desktop/sign/desktop" { capabilities = ["update"] }
EOT
}

resource "vault_policy" "zot" {
  name   = "zot-policy"
  policy = <<EOT
path "seaweedfs/creds/zot" { capabilities = ["read"] }
path "secret/data/zot-push" { capabilities = ["read"] }
EOT
}

resource "vault_kubernetes_auth_backend_role" "zot" {
  backend                          = vault_auth_backend.kubernetes.path
  role_name                        = "zot-role"
  bound_service_account_names      = ["zot"]
  bound_service_account_namespaces = ["zot"]
  audience                         = "openbao"
  token_policies                   = [vault_policy.zot.name]
  token_ttl                        = vault_aws_secret_backend.seaweedfs.default_lease_ttl_seconds
  token_max_ttl                    = vault_aws_secret_backend.seaweedfs.max_lease_ttl_seconds
}

# One role per desktop Issuer namespace
resource "vault_kubernetes_auth_backend_role" "desktop_issuer" {
  for_each                         = toset(["gateway", "kube-system", "observability", "seaweedfs", "tekton-pipelines"])
  backend                          = vault_auth_backend.kubernetes.path
  role_name                        = "desktop-issuer-${each.key}-role"
  bound_service_account_names      = ["openbao-desktop-issuer"]
  bound_service_account_namespaces = [each.key]
  audience                         = "vault://${each.key}/openbao-desktop-issuer"
  token_policies                   = [vault_policy.desktop_issuer.name]
  token_ttl                        = 3600
}

resource "vault_policy" "devcontainer" {
  name   = "devcontainer-policy"
  policy = <<EOT
path "database/creds/flows-app-role" { capabilities = ["read"] }
path "secret/data/mlflow/admin" { capabilities = ["read"] }
EOT
}

resource "vault_kubernetes_auth_backend_role" "devcontainer" {
  backend                          = vault_auth_backend.kubernetes.path
  role_name                        = "devcontainer-role"
  bound_service_account_names      = ["devcontainer"]
  bound_service_account_namespaces = ["devcontainer"]
  audience                         = "openbao"
  token_policies                   = [vault_policy.devcontainer.name]
  token_ttl                        = vault_database_secret_backend_role.flows_app_role.default_ttl
  token_max_ttl                    = vault_database_secret_backend_role.flows_app_role.max_ttl
}

resource "vault_policy" "flows" {
  name   = "flows-policy"
  policy = <<EOT
path "database/creds/flows-app-role" { capabilities = ["read"] }
EOT
}

resource "vault_kubernetes_auth_backend_role" "flows" {
  backend                          = vault_auth_backend.kubernetes.path
  role_name                        = "flows-role"
  bound_service_account_names      = ["flows"]
  bound_service_account_namespaces = ["flows"]
  audience                         = "openbao"
  token_policies                   = [vault_policy.flows.name, vault_policy.prefect_client.name]
  token_ttl                        = vault_database_secret_backend_role.flows_app_role.default_ttl
  token_max_ttl                    = vault_database_secret_backend_role.flows_app_role.max_ttl
}

resource "vault_policy" "prefect" {
  name   = "prefect-policy"
  policy = <<EOT
path "database/creds/prefect-app-role" { capabilities = ["read"] }
path "secret/data/prefect/auth" { capabilities = ["read"] }
EOT
}

resource "vault_kubernetes_auth_backend_role" "prefect" {
  backend                          = vault_auth_backend.kubernetes.path
  role_name                        = "prefect-role"
  bound_service_account_names      = ["prefect-server"]
  bound_service_account_namespaces = ["prefect"]
  audience                         = "openbao"
  token_policies                   = [vault_policy.prefect.name]
  token_ttl                        = vault_database_secret_backend_role.prefect_app_role.default_ttl
  token_max_ttl                    = vault_database_secret_backend_role.prefect_app_role.max_ttl
}

resource "vault_policy" "ml" {
  name   = "ml-policy"
  policy = <<EOT
path "secret/data/mlflow/admin" { capabilities = ["read"] }
EOT
}

resource "vault_kubernetes_auth_backend_role" "ml" {
  backend                          = vault_auth_backend.kubernetes.path
  role_name                        = "ml-role"
  bound_service_account_names      = ["ml"]
  bound_service_account_namespaces = ["ml"]
  audience                         = "openbao"
  token_policies                   = [vault_policy.ml.name]
  token_ttl                        = 3600
}

resource "vault_policy" "model_reader" {
  name   = "model-reader-policy"
  policy = <<EOT
path "secret/data/mlflow/reader" { capabilities = ["read"] }
EOT
}

resource "vault_kubernetes_auth_backend_role" "model_reader" {
  backend                          = vault_auth_backend.kubernetes.path
  role_name                        = "model-reader-role"
  bound_service_account_names      = ["model-reader"]
  bound_service_account_namespaces = ["ml"]
  audience                         = "openbao"
  token_policies                   = [vault_policy.model_reader.name]
  token_ttl                        = 3600
}

resource "vault_policy" "mlflow" {
  name   = "mlflow-policy"
  policy = <<EOT
path "database/creds/mlflow-app-role" { capabilities = ["read"] }
path "seaweedfs/creds/mlflow" { capabilities = ["read"] }
path "secret/data/mlflow/reader" { capabilities = ["read"] }
path "secret/data/mlflow/trainer" { capabilities = ["read"] }
path "secret/data/mlflow/admin" { capabilities = ["read"] }
EOT
}

resource "vault_kubernetes_auth_backend_role" "mlflow" {
  backend                          = vault_auth_backend.kubernetes.path
  role_name                        = "mlflow-role"
  bound_service_account_names      = ["mlflow"]
  bound_service_account_namespaces = ["mlflow"]
  audience                         = "openbao"
  token_policies                   = [vault_policy.mlflow.name]
  token_ttl                        = vault_database_secret_backend_role.mlflow_app_role.default_ttl
  token_max_ttl                    = vault_database_secret_backend_role.mlflow_app_role.max_ttl
}

resource "vault_policy" "prefect_client" {
  name   = "prefect-client"
  policy = <<EOT
path "secret/data/prefect/auth" { capabilities = ["read"] }
EOT
}

resource "vault_policy" "trainer" {
  name   = "trainer"
  policy = <<EOT
path "secret/data/mlflow/trainer" { capabilities = ["read"] }
EOT
}

resource "vault_kubernetes_auth_backend_role" "worker" {
  for_each                         = toset(["flows", "ml"])
  backend                          = vault_auth_backend.kubernetes.path
  role_name                        = "${each.key}-worker"
  bound_service_account_names      = ["prefect-worker"]
  bound_service_account_namespaces = [each.key]
  audience                         = "openbao"
  token_policies                   = [vault_policy.prefect_client.name]
  token_ttl                        = 3600
}

resource "vault_kubernetes_auth_backend_role" "run" {
  for_each = {
    flows = [vault_policy.prefect_client.name, vault_policy.flows.name]
    ml    = [vault_policy.prefect_client.name, vault_policy.trainer.name]
  }
  backend                          = vault_auth_backend.kubernetes.path
  role_name                        = "${each.key}-run"
  bound_service_account_names      = ["prefect-run"]
  bound_service_account_namespaces = ["${each.key}-runs"]
  audience                         = "openbao"
  token_policies                   = each.value
  token_ttl                        = each.key == "flows" ? vault_database_secret_backend_role.flows_app_role.default_ttl : 3600
  token_max_ttl                    = each.key == "flows" ? vault_database_secret_backend_role.flows_app_role.max_ttl : 3600
}
