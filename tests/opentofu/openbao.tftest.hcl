mock_provider "vault" {
  # OpenBao reports the imported intermediate, then the copy of its root
  mock_resource "vault_pki_secret_backend_intermediate_set_signed" {
    defaults = {
      imported_issuers = ["intermediate-issuer-id", "root-issuer-id"]
    }
  }
}
mock_provider "kubernetes" {}

# Mocks give every instance the same values
override_resource {
  target = vault_pki_secret_backend_root_cert.root["1"]
  values = {
    certificate = "root-g1-certificate"
    issuer_id   = "root-g1"
  }
}

override_resource {
  target = vault_pki_secret_backend_issuer.int["1"]
  values = {
    issuer_id = "int-g1"
  }
}

override_resource {
  target = vault_pki_secret_backend_issuer.desktop["1"]
  values = {
    issuer_id = "desktop-g1"
  }
}

override_resource {
  target = vault_pki_secret_backend_root_cert.root["2"]
  values = {
    certificate = "root-g2-certificate"
    issuer_id   = "root-g2"
  }
}

override_resource {
  target = vault_pki_secret_backend_issuer.int["2"]
  values = {
    issuer_id = "int-g2"
  }
}

override_resource {
  target = vault_pki_secret_backend_issuer.desktop["2"]
  values = {
    issuer_id = "desktop-g2"
  }
}

variables {
  internal_domain             = "cluster.internal"
  spiffe_trust_domain         = "cluster.internal"
  state_encryption_passphrase = "foo123"
  openbao_token               = "foo234"
  postgres_superuser_password = "foo345"
  grafana_admin_password      = "foo346"
  seaweedfs_admin_password    = "foo347"
  prefect_admin_password      = "foo348"
  secrets_wo_version          = "1"
  seaweedfs_s3_port           = 9000
  backup_bucket               = "foo-backups"
  loki_bucket                 = "foo-loki"
  mlflow_bucket               = "foo-mlflow"
  zot_bucket                  = "foo-zot"
  pki_generations             = ["1", "2"]
}

run "postgres_tls_is_verified" {
  command = plan

  assert {
    condition = (
      strcontains(vault_database_secret_backend_connection.postgres_cluster.postgresql[0].connection_url, "sslmode=verify-full&") &&
      strcontains(vault_database_secret_backend_connection.postgres_cluster.postgresql[0].connection_url, "sslrootcert=/openbao/userconfig/postgres-ca/ca.crt") &&
      !vault_database_secret_backend_connection.postgres_cluster.verify_connection
    )
    error_message = "PostgreSQL must use verified TLS with its mounted CA and defer connection checks until after bootstrap."
  }
}

run "database_roles_allowed" {
  command = plan

  assert {
    condition = alltrue([
      for role in [
        vault_database_secret_backend_role.ds_app_role,
        vault_database_secret_backend_role.grafana_app_role,
        vault_database_secret_backend_role.flows_app_role,
        vault_database_secret_backend_role.prefect_app_role,
        vault_database_secret_backend_role.mlflow_app_role,
      ] : contains(vault_database_secret_backend_connection.postgres_cluster.allowed_roles, role.name)
    ])
    error_message = "A database role is missing from postgres_cluster's allowed_roles."
  }
}

run "auth_roles_bound_narrowly" {
  command = plan

  assert {
    condition = alltrue([
      for role in [
        vault_kubernetes_auth_backend_role.databases,
        vault_kubernetes_auth_backend_role.cert_manager,
        vault_kubernetes_auth_backend_role.spire_server,
        vault_kubernetes_auth_backend_role.barman_s3,
        vault_kubernetes_auth_backend_role.grafana,
        vault_kubernetes_auth_backend_role.loki_s3,
        vault_kubernetes_auth_backend_role.zot,
        vault_kubernetes_auth_backend_role.devcontainer,
        vault_kubernetes_auth_backend_role.prefect,
        vault_kubernetes_auth_backend_role.worker["flows"],
        vault_kubernetes_auth_backend_role.worker["ml"],
        vault_kubernetes_auth_backend_role.run["flows"],
        vault_kubernetes_auth_backend_role.run["ml"],
        vault_kubernetes_auth_backend_role.model_reader,
        vault_kubernetes_auth_backend_role.mlflow,
        vault_kubernetes_auth_backend_role.seaweedfs_admin,
        vault_kubernetes_auth_backend_role.desktop_issuer["gateway"],
        vault_kubernetes_auth_backend_role.desktop_issuer["kube-system"],
        vault_kubernetes_auth_backend_role.desktop_issuer["observability"],
        vault_kubernetes_auth_backend_role.desktop_issuer["seaweedfs"],
        vault_kubernetes_auth_backend_role.desktop_issuer["tekton-pipelines"],
      ] : length(role.bound_service_account_names) == 1 && length(role.bound_service_account_namespaces) == 1
    ])
    error_message = "A Kubernetes auth role is bound to more than one ServiceAccount or namespace."
  }
}

run "leaf_profile_is_scoped" {
  command = plan

  assert {
    condition = (
      vault_pki_secret_backend_role.internal_server.server_flag &&
      vault_pki_secret_backend_role.internal_server.client_flag &&
      !vault_pki_secret_backend_role.internal_server.allow_ip_sans &&
      !vault_pki_secret_backend_role.internal_server.allow_glob_domains &&
      contains(vault_pki_secret_backend_role.internal_server.allowed_domains, var.internal_domain) &&
      contains(vault_pki_secret_backend_role.internal_server.allowed_domains, "hubble-grpc.cilium.io") &&
      contains(vault_pki_secret_backend_role.internal_server.allowed_domains, "hubble-relay.cilium.io") &&
      contains(vault_pki_secret_backend_role.internal_server.allowed_domains, "hubble-metrics.cilium.io") &&
      contains(vault_pki_secret_backend_role.internal_server.allowed_domains, "hubble-ui.cilium.io") &&
      !contains(vault_pki_secret_backend_role.internal_server.allowed_domains, "internal") &&
      !contains(vault_pki_secret_backend_role.internal_server.allowed_domains, "cilium.io")
    )
    error_message = "The shared profile must preserve Hubble mTLS while limiting names and rejecting IP SANs."
  }
}

run "policies_read_only" {
  command = plan

  assert {
    condition = alltrue([
      for policy in [
        vault_policy.databases,
        vault_policy.barman_s3,
        vault_policy.grafana,
        vault_policy.loki_s3,
        vault_policy.zot,
        vault_policy.devcontainer,
        vault_policy.flows,
        vault_policy.prefect,
        vault_policy.prefect_client,
        vault_policy.trainer,
        vault_policy.model_reader,
        vault_policy.mlflow,
        vault_policy.seaweedfs_admin,
        vault_policy.image_build,
      ] : length(regexall("capabilities\\s*=\\s*\\[\"read\"\\]", policy.policy)) == length(regexall("capabilities", policy.policy))
    ])
    error_message = "A policy grants more than read."
  }
}

run "seaweedfs_admin_key_shares_one_revision" {
  command = plan

  assert {
    condition     = vault_aws_secret_backend.seaweedfs.secret_key_wo_version == kubernetes_secret_v1.seaweedfs_credentials.data_wo_revision
    error_message = "OpenBao's seaweedfs mount and SeaweedFS's static identity must take a new admin key on the same revision."
  }
}

run "zot_credentials_are_scoped" {
  command = plan

  assert {
    condition = (
      toset(jsondecode(vault_aws_secret_backend_role.zot.policy_document).Statement[0].Resource) ==
      toset(["arn:aws:s3:::${var.zot_bucket}", "arn:aws:s3:::${var.zot_bucket}/*"]) &&
      toset(vault_kubernetes_auth_backend_role.zot.bound_service_account_names) == toset(["zot"]) &&
      toset(vault_kubernetes_auth_backend_role.zot.bound_service_account_namespaces) == toset(["zot"]) &&
      vault_kubernetes_auth_backend_role.zot.audience == "openbao" &&
      vault_kubernetes_auth_backend_role.zot.token_ttl >= vault_aws_secret_backend.seaweedfs.default_lease_ttl_seconds
    )
    error_message = "Zot must get credentials for its own bucket and only from its ServiceAccount."
  }
}

run "mlflow_credentials_are_scoped" {
  command = plan

  assert {
    condition = (
      toset(jsondecode(vault_aws_secret_backend_role.mlflow.policy_document).Statement[0].Resource) ==
      toset(["arn:aws:s3:::${var.mlflow_bucket}", "arn:aws:s3:::${var.mlflow_bucket}/*"])
    )
    error_message = "MLflow must get credentials for its own bucket."
  }
}

run "flows_logins_write_data_science" {
  command = plan

  assert {
    condition     = strcontains(one(vault_database_secret_backend_role.flows_app_role.creation_statements), "IN ROLE app_readwrite;")
    error_message = "Flows logins must join app_readwrite, the owner of data_science."
  }
}

run "csi_tokens_cover_secret_leases" {
  command = plan

  assert {
    condition = (
      vault_kubernetes_auth_backend_role.barman_s3.token_ttl >= vault_aws_secret_backend.seaweedfs.default_lease_ttl_seconds &&
      vault_kubernetes_auth_backend_role.barman_s3.token_max_ttl >= vault_aws_secret_backend.seaweedfs.max_lease_ttl_seconds
    )
    error_message = "Barman's CSI login token expires before its S3 lease, revoking the key before the next daily rotation."
  }

  assert {
    condition = (
      vault_kubernetes_auth_backend_role.loki_s3.token_ttl >= vault_aws_secret_backend.seaweedfs.default_lease_ttl_seconds &&
      vault_kubernetes_auth_backend_role.loki_s3.token_max_ttl >= vault_aws_secret_backend.seaweedfs.max_lease_ttl_seconds
    )
    error_message = "Loki's CSI login token expires before its S3 lease, revoking the key before the next daily rotation."
  }

  assert {
    condition = (
      vault_kubernetes_auth_backend_role.grafana.token_ttl >= vault_database_secret_backend_role.grafana_app_role.default_ttl &&
      vault_kubernetes_auth_backend_role.grafana.token_max_ttl >= vault_database_secret_backend_role.grafana_app_role.max_ttl
    )
    error_message = "Grafana's CSI login token expires before its database lease, revoking the login before the next daily rotation."
  }

  assert {
    condition     = vault_kubernetes_auth_backend_role.mlflow.token_ttl >= vault_aws_secret_backend.seaweedfs.default_lease_ttl_seconds
    error_message = "MLflow's CSI login token expires before its S3 lease, revoking the key before the next daily rotation."
  }
}

run "desktop_ca_is_constrained" {
  command = plan

  assert {
    condition = (
      toset(vault_pki_secret_backend_root_sign_intermediate.desktop[local.pki_newest_generation].permitted_dns_domains) == toset([var.internal_domain, "localhost", "kube-prometheus-stack-prometheus.observability.svc.cluster.local", "prometheus-operated.observability.svc.cluster.local"]) &&
      toset(vault_pki_secret_backend_role.desktop.allowed_domains) == toset([var.internal_domain, "localhost", "kube-prometheus-stack-prometheus.observability.svc.cluster.local", "prometheus-operated.observability.svc.cluster.local"]) &&
      !vault_pki_secret_backend_role.desktop.allow_ip_sans &&
      !vault_pki_secret_backend_role.desktop.client_flag
    )
    error_message = "The desktop CA must sign only the internal domain, localhost and Prometheus's Service names, without IP SANs or client certificates."
  }
}

run "image_build_cert_role_is_scoped" {
  command = plan

  assert {
    condition = (
      vault_cert_auth_backend_role.image_build.allowed_uri_sans == toset(["spiffe://cluster.internal/ns/tekton-ci/sa/image-build"]) &&
      vault_cert_auth_backend_role.image_build.token_policies == toset([vault_policy.image_build.name]) &&
      strcontains(vault_policy.image_build.policy, "path \"secret/data/zot-push\"") &&
      length(regexall("path", vault_policy.image_build.policy)) == 1
    )
    error_message = "The image-build cert role must trust only image-build's SPIFFE ID and read only secret/zot-push."
  }
}

run "newest_generation_is_default" {
  command = apply

  assert {
    condition = (
      vault_pki_secret_backend_config_issuers.pki.default == "root-g2" &&
      vault_pki_secret_backend_config_issuers.pki_int.default == "int-g2" &&
      vault_pki_secret_backend_config_issuers.pki_desktop.default == "desktop-g2"
    )
    error_message = "Each PKI mount must issue from the newest generation, or SPIRE and cert-manager stay on the old root."
  }
}

run "each_generation_signs_its_own_intermediates" {
  command = apply

  assert {
    condition = alltrue(flatten([
      for generation in var.pki_generations : [
        vault_pki_secret_backend_root_sign_intermediate.int_signed[generation].issuer_ref == vault_pki_secret_backend_root_cert.root[generation].issuer_id,
        vault_pki_secret_backend_root_sign_intermediate.desktop[generation].issuer_ref == vault_pki_secret_backend_root_cert.root[generation].issuer_id,
      ]
    ]))
    error_message = "A generation's intermediates must be signed by its own root, not by the mount's default."
  }
}

run "bundle_carries_every_live_root" {
  command = apply

  assert {
    condition     = kubernetes_secret_v1.openbao_root_cas.data["ca.crt"] == "root-g1-certificate\nroot-g2-certificate"
    error_message = "Secret openbao-root-cas must carry every live root, or certificates from an older generation stop verifying before they are reissued."
  }
}

run "model_reader_only_reads_its_password" {
  command = plan

  assert {
    condition     = trimspace(vault_policy.model_reader.policy) == "path \"secret/data/mlflow/reader\" { capabilities = [\"read\"] }"
    error_message = "A model download only needs the reader password."
  }
}

run "prefect_access_is_scoped_by_module" {
  command = plan

  assert {
    condition = alltrue([
      for module, role in vault_kubernetes_auth_backend_role.worker :
      role.token_policies == toset([vault_policy.prefect_client.name]) &&
      role.bound_service_account_namespaces == toset([module]) &&
      role.bound_service_account_names == toset(["prefect-worker"])
    ])
    error_message = "Workers should receive only the Prefect login in their own module."
  }

  assert {
    condition = alltrue([
      for module, role in vault_kubernetes_auth_backend_role.run :
      role.bound_service_account_namespaces == toset(["${module}-runs"]) &&
      role.bound_service_account_names == toset(["prefect-run"]) &&
      role.token_policies == toset([vault_policy.prefect_client.name, module == "flows" ? vault_policy.flows.name : vault_policy.trainer.name])
    ])
    error_message = "Run roles should grant the Prefect login and only the matching application policy."
  }

  assert {
    condition = (
      trimspace(vault_policy.prefect_client.policy) == "path \"secret/data/prefect/auth\" { capabilities = [\"read\"] }" &&
      trimspace(vault_policy.trainer.policy) == "path \"secret/data/mlflow/trainer\" { capabilities = [\"read\"] }" &&
      trimspace(vault_policy.flows.policy) == "path \"database/creds/flows-app-role\" { capabilities = [\"read\"] }"
    )
    error_message = "Check the Prefect, trainer and database credential paths."
  }
}
