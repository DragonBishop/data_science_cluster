resource "vault_mount" "db" {
  path = "database"
  type = "database"
}

resource "vault_database_secret_backend_connection" "postgres_cluster" {
  backend       = vault_mount.db.path
  name          = "postgres-cluster"
  allowed_roles = ["ds-app-role", "flows-app-role", "grafana-app-role", "mlflow-app-role", "prefect-app-role"]
  # Flux creates postgres-cluster-rw after this apply
  verify_connection = false

  postgresql {
    connection_url      = "postgresql://{{username}}:{{password}}@postgres-cluster-rw.databases.svc.cluster.local:5432/postgres?sslmode=verify-full&sslrootcert=/openbao/userconfig/postgres-ca/ca.crt"
    username            = "postgres"
    password_wo         = var.postgres_superuser_password
    password_wo_version = var.secrets_wo_version
  }
}

resource "vault_database_secret_backend_role" "ds_app_role" {
  backend = vault_mount.db.path
  name    = "ds-app-role"
  db_name = vault_database_secret_backend_connection.postgres_cluster.name
  creation_statements = [
    "CREATE ROLE \"{{name}}\" WITH LOGIN PASSWORD '{{password}}' VALID UNTIL '{{expiration}}' IN ROLE app_readwrite; ALTER ROLE \"{{name}}\" SET role = app_readwrite;"
  ]
  default_ttl = 10800 # 3h
  max_ttl     = 86400 # 24h
}

resource "vault_database_secret_backend_role" "grafana_app_role" {
  backend = vault_mount.db.path
  name    = "grafana-app-role"
  db_name = vault_database_secret_backend_connection.postgres_cluster.name
  creation_statements = [
    "CREATE ROLE \"{{name}}\" WITH LOGIN PASSWORD '{{password}}' VALID UNTIL '{{expiration}}' IN ROLE grafana_readwrite; ALTER ROLE \"{{name}}\" SET role = grafana_readwrite;"
  ]
  default_ttl = 345600 # 4d
  max_ttl     = 345600 # 4d
}

resource "vault_database_secret_backend_role" "flows_app_role" {
  backend = vault_mount.db.path
  name    = "flows-app-role"
  db_name = vault_database_secret_backend_connection.postgres_cluster.name
  creation_statements = [
    "CREATE ROLE \"{{name}}\" WITH LOGIN PASSWORD '{{password}}' VALID UNTIL '{{expiration}}' IN ROLE app_readwrite; ALTER ROLE \"{{name}}\" SET role = app_readwrite;"
  ]
  default_ttl = 345600 # 4d
  max_ttl     = 345600 # 4d
}

resource "vault_database_secret_backend_role" "prefect_app_role" {
  backend = vault_mount.db.path
  name    = "prefect-app-role"
  db_name = vault_database_secret_backend_connection.postgres_cluster.name
  creation_statements = [
    "CREATE ROLE \"{{name}}\" WITH LOGIN PASSWORD '{{password}}' VALID UNTIL '{{expiration}}' IN ROLE prefect_readwrite; ALTER ROLE \"{{name}}\" SET role = prefect_readwrite;"
  ]
  default_ttl = 345600 # 4d
  max_ttl     = 345600 # 4d
}

resource "vault_database_secret_backend_role" "mlflow_app_role" {
  backend = vault_mount.db.path
  name    = "mlflow-app-role"
  db_name = vault_database_secret_backend_connection.postgres_cluster.name
  creation_statements = [
    "CREATE ROLE \"{{name}}\" WITH LOGIN PASSWORD '{{password}}' VALID UNTIL '{{expiration}}' IN ROLE mlflow_readwrite; ALTER ROLE \"{{name}}\" SET role = mlflow_readwrite;"
  ]
  default_ttl = 345600 # 4d
  max_ttl     = 345600 # 4d
}
