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

override_resource {
  target = vault_pki_secret_backend_root_cert.spire["1"]
  values = {
    certificate = "spire-root-g1-certificate"
    issuer_id   = "spire-root-g1"
  }
}

override_resource {
  target = vault_pki_secret_backend_root_cert.spire["2"]
  values = {
    certificate = "spire-root-g2-certificate"
    issuer_id   = "spire-root-g2"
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
  secrets_wo_version          = 42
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

run "database_roles_and_grants" {
  command = plan

  assert {
    condition = (
      vault_mount.db.path == "database" &&
      vault_database_secret_backend_connection.postgres_cluster.name == "postgres-cluster" &&
      toset(vault_database_secret_backend_connection.postgres_cluster.allowed_roles) == toset([
        "ds-app-role", "flows-app-role", "grafana-app-role", "mlflow-app-role", "prefect-app-role"
      ])
    )
    error_message = "Only the five application roles may issue logins on postgres-cluster."
  }

  assert {
    condition = alltrue([
      for name, spec in {
        ds      = { role = vault_database_secret_backend_role.ds_app_role, owner = "app_readwrite" }
        flows   = { role = vault_database_secret_backend_role.flows_app_role, owner = "app_readwrite" }
        grafana = { role = vault_database_secret_backend_role.grafana_app_role, owner = "grafana_readwrite" }
        mlflow  = { role = vault_database_secret_backend_role.mlflow_app_role, owner = "mlflow_readwrite" }
        prefect = { role = vault_database_secret_backend_role.prefect_app_role, owner = "prefect_readwrite" }
      } :
      spec.role.name == "${name}-app-role" &&
      spec.role.backend == "database" && spec.role.db_name == "postgres-cluster" &&
      spec.role.default_ttl == (name == "ds" ? 10800 : 345600) &&
      spec.role.max_ttl == (name == "ds" ? 86400 : 345600) &&
      # Use the plugin's default revocation SQL.
      try(length(spec.role.revocation_statements), 0) == 0 &&
      one(spec.role.creation_statements) == "CREATE ROLE \"{{name}}\" WITH LOGIN PASSWORD '{{password}}' VALID UNTIL '{{expiration}}' IN ROLE ${spec.owner}; ALTER ROLE \"{{name}}\" SET role = ${spec.owner};"
    ])
    error_message = "A database login changed its owner, grants, expiry or revocation behavior."
  }
}

run "kubernetes_login_contract" {
  command = plan

  assert {
    condition = (
      vault_auth_backend.kubernetes.type == "kubernetes" &&
      vault_kubernetes_auth_backend_config.config.backend == vault_auth_backend.kubernetes.path &&
      vault_kubernetes_auth_backend_config.config.kubernetes_host == "https://kubernetes.default.svc" &&
      toset(keys(vault_kubernetes_auth_backend_role.worker)) == toset(["flows", "ml"]) &&
      toset(keys(vault_kubernetes_auth_backend_role.run)) == toset(["flows", "ml"]) &&
      toset(keys(vault_kubernetes_auth_backend_role.desktop_issuer)) == toset(["gateway", "kube-system", "observability", "seaweedfs", "tekton-pipelines"])
    )
    error_message = "Check the Kubernetes auth endpoint and the complete set of worker, run and Issuer namespaces."
  }

  # Namespace, ServiceAccount, audience, policies.
  assert {
    condition = { for role in [
      vault_kubernetes_auth_backend_role.databases,
      vault_kubernetes_auth_backend_role.cert_manager,
      vault_kubernetes_auth_backend_role.spire_server,
      vault_kubernetes_auth_backend_role.barman_s3,
      vault_kubernetes_auth_backend_role.grafana,
      vault_kubernetes_auth_backend_role.loki_s3,
      vault_kubernetes_auth_backend_role.zot,
      vault_kubernetes_auth_backend_role.devcontainer,
      vault_kubernetes_auth_backend_role.prefect,
      vault_kubernetes_auth_backend_role.model_reader,
      vault_kubernetes_auth_backend_role.mlflow,
      vault_kubernetes_auth_backend_role.seaweedfs_admin,
      vault_kubernetes_auth_backend_role.worker["flows"],
      vault_kubernetes_auth_backend_role.worker["ml"],
      vault_kubernetes_auth_backend_role.run["flows"],
      vault_kubernetes_auth_backend_role.run["ml"],
      ] : role.role_name => [
      one(role.bound_service_account_namespaces), one(role.bound_service_account_names),
      role.audience, role.token_policies
      ] if role.backend == vault_auth_backend.kubernetes.path } == {
      databases-role        = ["databases", "databases-openbao-auth", "openbao", toset(["databases-policy"])]
      cert-manager-pki-role = ["cert-manager", "cert-manager", "vault://openbao-pki-issuer", toset(["cert-manager-pki-policy"])]
      spire-server-role     = ["spire", "spire-server", "openbao", toset(["spire-server-policy"])]
      barman-s3-role        = ["databases", "barman-s3-credentials", "openbao", toset(["barman-s3-policy"])]
      grafana-role          = ["observability", "grafana", "openbao", toset(["grafana-policy"])]
      loki-s3-role          = ["observability", "loki", "openbao", toset(["loki-s3-policy"])]
      zot-role              = ["zot", "zot", "openbao", toset(["zot-policy"])]
      devcontainer-role     = ["devcontainer", "devcontainer", "openbao", toset(["devcontainer-policy"])]
      prefect-role          = ["prefect", "prefect-server", "openbao", toset(["prefect-policy"])]
      model-reader-role     = ["ml", "model-reader", "openbao", toset(["model-reader-policy"])]
      mlflow-role           = ["mlflow", "mlflow", "openbao", toset(["mlflow-policy"])]
      seaweedfs-admin-role  = ["seaweedfs", "seaweedfs-admin", "openbao", toset(["seaweedfs-admin-policy"])]
      flows-worker          = ["flows", "prefect-worker", "openbao", toset(["prefect-client"])]
      ml-worker             = ["ml", "prefect-worker", "openbao", toset(["prefect-client"])]
      flows-run             = ["flows-runs", "prefect-run", "openbao", toset(["flows-policy", "prefect-client"])]
      ml-run                = ["ml-runs", "prefect-run", "openbao", toset(["prefect-client", "trainer"])]
    }
    error_message = "A Kubernetes role changed its identity, audience or attached policies."
  }

  assert {
    condition = alltrue([
      for ns, role in vault_kubernetes_auth_backend_role.desktop_issuer :
      role.backend == vault_auth_backend.kubernetes.path &&
      role.role_name == "desktop-issuer-${ns}-role" &&
      role.bound_service_account_names == toset(["openbao-desktop-issuer"]) &&
      role.bound_service_account_namespaces == toset([ns]) &&
      role.audience == "vault://${ns}/openbao-desktop-issuer" &&
      role.token_policies == toset(["desktop-issuer-policy"]) && role.token_ttl == 3600
    ])
    error_message = "Each desktop Issuer must authenticate only in its own namespace."
  }
}

run "exact_policy_grants" {
  command = plan

  assert {
    condition = alltrue([
      for name, grant in {
        "databases-policy"    = { policy = vault_policy.databases, paths = ["database/creds/ds-app-role"] },
        "barman-s3-policy"    = { policy = vault_policy.barman_s3, paths = ["seaweedfs/creds/barman"] },
        "grafana-policy"      = { policy = vault_policy.grafana, paths = ["database/creds/grafana-app-role", "secret/data/grafana/admin"] },
        "loki-s3-policy"      = { policy = vault_policy.loki_s3, paths = ["seaweedfs/creds/loki"] },
        "zot-policy"          = { policy = vault_policy.zot, paths = ["seaweedfs/creds/zot", "secret/data/zot-push"] },
        "devcontainer-policy" = { policy = vault_policy.devcontainer, paths = ["database/creds/flows-app-role", "secret/data/mlflow/admin"] },
        "flows-policy"        = { policy = vault_policy.flows, paths = ["database/creds/flows-app-role"] },
        "prefect-policy"      = { policy = vault_policy.prefect, paths = ["database/creds/prefect-app-role", "secret/data/prefect/auth"] },
        "prefect-client"      = { policy = vault_policy.prefect_client, paths = ["secret/data/prefect/auth"] },
        "trainer"             = { policy = vault_policy.trainer, paths = ["secret/data/mlflow/trainer"] },
        "model-reader-policy" = { policy = vault_policy.model_reader, paths = ["secret/data/mlflow/reader"] },
        "mlflow-policy" = { policy = vault_policy.mlflow, paths = [
          "database/creds/mlflow-app-role", "seaweedfs/creds/mlflow", "secret/data/mlflow/reader",
          "secret/data/mlflow/trainer", "secret/data/mlflow/admin"
        ] },
        "seaweedfs-admin-policy" = { policy = vault_policy.seaweedfs_admin, paths = ["secret/data/seaweedfs/admin"] },
        "image-build-policy"     = { policy = vault_policy.image_build, paths = ["secret/data/zot-push"] },
      } :
      grant.policy.name == name &&
      toset(split("\n", trimspace(grant.policy.policy))) == toset([
        for path in grant.paths : "path \"${path}\" { capabilities = [\"read\"] }"
      ])
    ])
    error_message = "Workload policies must grant read on exactly the expected paths."
  }

  assert {
    condition = (
      vault_policy.cert_manager_pki.name == "cert-manager-pki-policy" &&
      vault_policy.desktop_issuer.name == "desktop-issuer-policy" &&
      vault_policy.spire_server.name == "spire-server-policy" &&
      trimspace(vault_policy.cert_manager_pki.policy) == "path \"pki_int/sign/internal-server\" { capabilities = [\"update\"] }" &&
      trimspace(vault_policy.desktop_issuer.policy) == "path \"pki_desktop/sign/desktop\" { capabilities = [\"update\"] }" &&
      trimspace(vault_policy.spire_server.policy) == "path \"pki_spire/root/sign-intermediate\" { capabilities = [\"update\"] }"
    )
    error_message = "Each signer should have update access to its own signing endpoint only."
  }
}

run "bucket_isolation" {
  command = plan

  assert {
    condition = alltrue([
      for name, spec in {
        barman = { role = vault_aws_secret_backend_role.barman, bucket = var.backup_bucket }
        loki   = { role = vault_aws_secret_backend_role.loki, bucket = var.loki_bucket }
        mlflow = { role = vault_aws_secret_backend_role.mlflow, bucket = var.mlflow_bucket }
        zot    = { role = vault_aws_secret_backend_role.zot, bucket = var.zot_bucket }
      } :
      spec.role.name == name && spec.role.backend == "seaweedfs" && spec.role.credential_type == "iam_user" &&
      jsondecode(spec.role.policy_document) == {
        Version = "2012-10-17"
        Statement = [{
          Effect   = "Allow", Action = ["s3:*"]
          Resource = ["arn:aws:s3:::${spec.bucket}", "arn:aws:s3:::${spec.bucket}/*"]
        }]
      }
    ])
    error_message = "Each SeaweedFS role must grant access to its own bucket and objects only."
  }
}

run "token_and_lease_lifetimes" {
  command = plan

  assert {
    condition = (
      vault_aws_secret_backend.seaweedfs.default_lease_ttl_seconds == 345600 &&
      vault_aws_secret_backend.seaweedfs.max_lease_ttl_seconds == 345600 &&
      alltrue([for role in [
        vault_kubernetes_auth_backend_role.barman_s3, vault_kubernetes_auth_backend_role.loki_s3,
        vault_kubernetes_auth_backend_role.zot, vault_kubernetes_auth_backend_role.mlflow,
        vault_kubernetes_auth_backend_role.grafana, vault_kubernetes_auth_backend_role.prefect,
        vault_kubernetes_auth_backend_role.devcontainer, vault_kubernetes_auth_backend_role.run["flows"]
      ] : role.token_ttl == 345600 && role.token_max_ttl == 345600])
    )
    error_message = "CSI tokens must cover the full four-day database and S3 leases."
  }

  assert {
    condition = (
      vault_kubernetes_auth_backend_role.databases.token_ttl == 86400 &&
      vault_cert_auth_backend_role.image_build.token_ttl == 600 &&
      alltrue([for role in [
        vault_kubernetes_auth_backend_role.cert_manager, vault_kubernetes_auth_backend_role.spire_server,
        vault_kubernetes_auth_backend_role.seaweedfs_admin, vault_kubernetes_auth_backend_role.model_reader,
        vault_kubernetes_auth_backend_role.worker["flows"], vault_kubernetes_auth_backend_role.worker["ml"],
        vault_kubernetes_auth_backend_role.run["ml"]
      ] : role.token_ttl == 3600])
    )
    error_message = "Check the lifetimes of client, issuer, build and static credential tokens."
  }
}

run "seaweedfs_admin_key_shares_one_revision" {
  command = plan

  assert {
    condition     = vault_aws_secret_backend.seaweedfs.secret_key_wo_version == kubernetes_secret_v1.seaweedfs_credentials.data_wo_revision
    error_message = "OpenBao's seaweedfs mount and SeaweedFS's static identity must take a new admin key on the same revision."
  }
}

run "leaf_profile_is_scoped" {
  command = plan

  assert {
    condition = (
      vault_pki_secret_backend_role.internal_server.max_ttl == "2592000" &&
      vault_pki_secret_backend_role.internal_server.server_flag &&
      vault_pki_secret_backend_role.internal_server.client_flag &&
      !vault_pki_secret_backend_role.internal_server.allow_ip_sans &&
      !vault_pki_secret_backend_role.internal_server.allow_glob_domains &&
      toset(vault_pki_secret_backend_role.internal_server.allowed_domains) == toset([
        var.internal_domain, "svc.cluster.local", "localhost",
        "hubble-grpc.cilium.io", "hubble-relay.cilium.io", "hubble-metrics.cilium.io", "hubble-ui.cilium.io",
        "seaweedfs-all-in-one", "seaweedfs-all-in-one.seaweedfs",
        "seaweedfs-all-in-one.seaweedfs.svc", "seaweedfs-all-in-one.seaweedfs.svc.cluster.local",
        "kube-prometheus-stack-operator", "kube-prometheus-stack-operator.observability.svc"
      ])
    )
    error_message = "The shared profile must preserve Hubble mTLS while limiting names and rejecting IP SANs."
  }
}

run "desktop_ca_is_constrained" {
  command = plan

  assert {
    condition = (
      toset(vault_pki_secret_backend_root_sign_intermediate.desktop[local.pki_newest_generation].permitted_dns_domains) == toset([var.internal_domain, "localhost", "kube-prometheus-stack-prometheus.observability.svc.cluster.local", "prometheus-operated.observability.svc.cluster.local"]) &&
      toset(vault_pki_secret_backend_role.desktop.allowed_domains) == toset([var.internal_domain, "localhost", "kube-prometheus-stack-prometheus.observability.svc.cluster.local", "prometheus-operated.observability.svc.cluster.local"]) &&
      vault_pki_secret_backend_role.desktop.server_flag &&
      vault_pki_secret_backend_role.desktop.max_ttl == "2592000" &&
      !vault_pki_secret_backend_role.desktop.allow_glob_domains &&
      !vault_pki_secret_backend_role.desktop.allow_ip_sans &&
      !vault_pki_secret_backend_role.desktop.client_flag
    )
    error_message = "The desktop CA must sign only the internal domain, localhost and Prometheus's Service names, without IP SANs or client certificates."
  }
}

run "spire_root_is_apart" {
  command = apply

  assert {
    condition = (
      vault_mount.pki_spire.path == "pki_spire" &&
      vault_cert_auth_backend_role.image_build.certificate == kubernetes_secret_v1.openbao_spire_cas.data["ca.crt"]
    )
    error_message = "SPIRE's CA must chain to its own root, which image-build's cert auth trusts."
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

run "initial_generation" {
  command = apply
  variables { pki_generations = ["1"] }

  assert {
    condition = (
      vault_pki_secret_backend_config_issuers.pki.default == "root-g1" &&
      vault_pki_secret_backend_config_issuers.pki_int.default == "int-g1" &&
      vault_pki_secret_backend_config_issuers.pki_desktop.default == "desktop-g1" &&
      vault_pki_secret_backend_config_issuers.pki_spire.default == "spire-root-g1" &&
      kubernetes_secret_v1.openbao_root_cas.data["ca.crt"] == "root-g1-certificate" &&
      kubernetes_secret_v1.openbao_spire_cas.data["ca.crt"] == "spire-root-g1-certificate"
    )
    error_message = "Bootstrap must use the only available generation."
  }
}

run "newest_generation_is_default" {
  command = apply

  assert {
    condition = (
      vault_pki_secret_backend_config_issuers.pki.default == "root-g2" &&
      vault_pki_secret_backend_config_issuers.pki_int.default == "int-g2" &&
      vault_pki_secret_backend_config_issuers.pki_desktop.default == "desktop-g2" &&
      vault_pki_secret_backend_config_issuers.pki_spire.default == "spire-root-g2"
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

run "retire_old_generation" {
  command = apply
  variables { pki_generations = ["2"] }

  assert {
    condition = (
      keys(vault_pki_secret_backend_root_cert.root) == ["2"] &&
      keys(vault_pki_secret_backend_issuer.int) == ["2"] &&
      keys(vault_pki_secret_backend_issuer.desktop) == ["2"] &&
      keys(vault_pki_secret_backend_root_cert.spire) == ["2"] &&
      vault_pki_secret_backend_config_issuers.pki.default == "root-g2" &&
      vault_pki_secret_backend_config_issuers.pki_int.default == "int-g2" &&
      vault_pki_secret_backend_config_issuers.pki_desktop.default == "desktop-g2" &&
      vault_pki_secret_backend_config_issuers.pki_spire.default == "spire-root-g2" &&
      kubernetes_secret_v1.openbao_root_cas.data["ca.crt"] == "root-g2-certificate" &&
      kubernetes_secret_v1.openbao_spire_cas.data["ca.crt"] == "spire-root-g2-certificate"
    )
    error_message = "Retiring generation 1 must remove its issuers and trust anchor without changing the active issuers."
  }
}

# Molecule checks write-only values in OpenBao.
run "provisioned_password_versions" {
  command = plan

  assert {
    condition = (
      vault_mount.kv.path == "secret" && vault_mount.kv.options["version"] == "2" &&
      vault_database_secret_backend_connection.postgres_cluster.postgresql[0].password_wo_version == var.secrets_wo_version &&
      alltrue([for name, secret in {
        "grafana/admin"   = vault_kv_secret_v2.grafana_admin
        "seaweedfs/admin" = vault_kv_secret_v2.seaweedfs_admin
        "prefect/auth"    = vault_kv_secret_v2.prefect_auth
      } : secret.mount == "secret" && secret.name == name && secret.data_json_wo_version == var.secrets_wo_version])
    )
    error_message = "The supplied passwords must all follow the provisioned write-only version."
  }

  assert {
    condition = alltrue([for name, secret in {
      "mlflow/admin"   = vault_kv_secret_v2.mlflow_admin
      "mlflow/reader"  = vault_kv_secret_v2.model_reader
      "mlflow/trainer" = vault_kv_secret_v2.trainer
      "zot-push"       = vault_kv_secret_v2.zot_push
    } : secret.mount == "secret" && secret.name == name && secret.data_json_wo_version == 1])
    error_message = "Provisioning a new admin password must leave generated credentials on their independent version."
  }
}
