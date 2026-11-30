mock_provider "vault" {}

variables {
  internal_domain             = "cluster.internal"
  state_encryption_passphrase = "foo123"
  openbao_token               = "foo234"
  postgres_superuser_password = "foo345"
  secrets_wo_version          = "1"
  seaweedfs_access_key        = "foo456"
  seaweedfs_secret_key        = "foo567"
  seaweedfs_s3_port           = 9000
  backup_bucket               = "foo-backups"
  snapshot_bucket             = "foo-snapshots"
  loki_bucket                 = "foo-loki"
  zot_bucket                  = "foo-zot"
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
        vault_kubernetes_auth_backend_role.openbao_snapshot_s3,
        vault_kubernetes_auth_backend_role.openbao_snapshot,
        vault_kubernetes_auth_backend_role.grafana,
        vault_kubernetes_auth_backend_role.loki_s3,
        vault_kubernetes_auth_backend_role.zot,
        vault_kubernetes_auth_backend_role.desktop_issuer["gateway"],
        vault_kubernetes_auth_backend_role.desktop_issuer["kube-system"],
        vault_kubernetes_auth_backend_role.desktop_issuer["observability"],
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
        vault_policy.openbao_snapshot_s3,
        vault_policy.openbao_snapshot,
        vault_policy.grafana,
        vault_policy.loki_s3,
        vault_policy.zot,
        vault_policy.image_build,
      ] : length(regexall("capabilities\\s*=\\s*\\[\"read\"\\]", policy.policy)) == length(regexall("capabilities", policy.policy))
    ])
    error_message = "A policy grants more than read."
  }
}

run "seaweedfs_lease_ttl" {
  command = plan

  assert {
    condition     = vault_aws_secret_backend.seaweedfs.default_lease_ttl_seconds == 345600 && vault_aws_secret_backend.seaweedfs.max_lease_ttl_seconds == 345600
    error_message = "The seaweedfs mount's lease is not 4 days, so each daily rotation leaves a SeaweedFS IAM user alive for longer."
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
      vault_kubernetes_auth_backend_role.openbao_snapshot_s3.token_ttl >= vault_aws_secret_backend.seaweedfs.default_lease_ttl_seconds &&
      vault_kubernetes_auth_backend_role.openbao_snapshot_s3.token_max_ttl >= vault_aws_secret_backend.seaweedfs.max_lease_ttl_seconds
    )
    error_message = "The OpenBao snapshot holder's CSI login token expires before its S3 lease, revoking the key before the next daily rotation."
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
}

run "desktop_ca_is_constrained" {
  command = plan

  assert {
    condition = (
      toset(vault_pki_secret_backend_root_sign_intermediate.desktop.permitted_dns_domains) == toset([var.internal_domain, "localhost", "kube-prometheus-stack-prometheus.observability.svc.cluster.local", "prometheus-operated.observability.svc.cluster.local"]) &&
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
      vault_cert_auth_backend_role.image_build.allowed_uri_sans == toset(["spiffe://cluster.internal/ns/tekton-pipelines/sa/image-build"]) &&
      vault_cert_auth_backend_role.image_build.token_policies == toset([vault_policy.image_build.name]) &&
      strcontains(vault_policy.image_build.policy, "path \"secret/data/zot-push\"") &&
      length(regexall("path", vault_policy.image_build.policy)) == 1
    )
    error_message = "The image-build cert role must trust only image-build's SPIFFE ID and read only secret/zot-push."
  }
}
