locals {
  ca_permitted_dns_domains = [
    "localhost",
    "seaweedfs-all-in-one", "seaweedfs-all-in-one.seaweedfs",
    "seaweedfs-all-in-one.seaweedfs.svc", "seaweedfs-all-in-one.seaweedfs.svc.cluster.local",
    "kube-prometheus-stack-operator", "kube-prometheus-stack-operator.observability.svc",
    "internal", "cilium.io", "cluster.local", "hubble-relay",
  ]
  leaf_pki_domains = [
    var.internal_domain,
    "svc.cluster.local",
    "hubble-grpc.cilium.io", "hubble-relay.cilium.io", "hubble-metrics.cilium.io", "hubble-ui.cilium.io",
    "seaweedfs-all-in-one", "seaweedfs-all-in-one.seaweedfs",
    "seaweedfs-all-in-one.seaweedfs.svc", "seaweedfs-all-in-one.seaweedfs.svc.cluster.local",
    "kube-prometheus-stack-operator", "kube-prometheus-stack-operator.observability.svc",
    "localhost",
  ]
}

# Add a generation to rotate the PKI, and remove the oldest once the cluster runs on the newest
variable "pki_generations" {
  type        = list(string)
  description = "PKI generations, oldest first. The newest signs every new certificate."
  default     = ["1"]
}

locals {
  pki_newest_generation = var.pki_generations[length(var.pki_generations) - 1]
}

resource "vault_mount" "pki_root" {
  path                  = "pki"
  type                  = "pki"
  max_lease_ttl_seconds = 315360000 #10y
}

resource "vault_pki_secret_backend_key" "root" {
  for_each = toset(var.pki_generations)
  backend  = vault_mount.pki_root.path
  type     = "internal"
  key_name = "root-g${each.key}"
  key_type = "ec"
  key_bits = 256
}

resource "vault_pki_secret_backend_root_cert" "root" {
  for_each    = toset(var.pki_generations)
  backend     = vault_mount.pki_root.path
  type        = "existing"
  key_ref     = vault_pki_secret_backend_key.root[each.key].key_id
  common_name = "data-science-cluster Root CA G${each.key}"
  ttl         = "315360000"
  issuer_name = "root-g${each.key}"
}

resource "vault_mount" "pki_int" {
  path                  = "pki_int"
  type                  = "pki"
  max_lease_ttl_seconds = 63072000 # 2y
}

resource "vault_pki_secret_backend_key" "int" {
  for_each = toset(var.pki_generations)
  backend  = vault_mount.pki_int.path
  type     = "internal"
  key_name = "int-g${each.key}"
  key_type = "ec"
  key_bits = 256
}

resource "vault_pki_secret_backend_intermediate_cert_request" "int" {
  for_each    = toset(var.pki_generations)
  backend     = vault_mount.pki_int.path
  type        = "existing"
  key_ref     = vault_pki_secret_backend_key.int[each.key].key_id
  common_name = "data-science-cluster Intermediate CA G${each.key}"
}

resource "vault_pki_secret_backend_root_sign_intermediate" "int_signed" {
  for_each              = toset(var.pki_generations)
  backend               = vault_mount.pki_root.path
  issuer_ref            = vault_pki_secret_backend_root_cert.root[each.key].issuer_id
  csr                   = vault_pki_secret_backend_intermediate_cert_request.int[each.key].csr
  common_name           = "data-science-cluster Intermediate CA G${each.key}"
  ttl                   = "63072000"
  permitted_dns_domains = local.ca_permitted_dns_domains
}

# Imports the intermediate, then a copy of its root
resource "vault_pki_secret_backend_intermediate_set_signed" "int" {
  for_each    = toset(var.pki_generations)
  backend     = vault_mount.pki_int.path
  certificate = vault_pki_secret_backend_root_sign_intermediate.int_signed[each.key].certificate_bundle
}

# Removing a generation deletes its imported issuers
resource "vault_pki_secret_backend_issuer" "int" {
  for_each    = toset(var.pki_generations)
  backend     = vault_mount.pki_int.path
  issuer_ref  = vault_pki_secret_backend_intermediate_set_signed.int[each.key].imported_issuers[0]
  issuer_name = "int-g${each.key}"
}

resource "vault_pki_secret_backend_issuer" "int_root" {
  for_each    = toset(var.pki_generations)
  backend     = vault_mount.pki_int.path
  issuer_ref  = vault_pki_secret_backend_intermediate_set_signed.int[each.key].imported_issuers[1]
  issuer_name = "root-g${each.key}"
}

resource "vault_pki_secret_backend_role" "internal_server" {
  backend            = vault_mount.pki_int.path
  name               = "internal-server"
  allowed_domains    = local.leaf_pki_domains
  allow_bare_domains = true
  allow_subdomains   = true
  allow_glob_domains = false
  allow_ip_sans      = false
  server_flag        = true
  client_flag        = true
  require_cn         = false
  key_type           = "any"
  ttl                = 2592000
  max_ttl            = 2592000
  no_store           = true # cert-manager stores the certificates
}

# Desktop CA for the internal domain and localhost
locals {
  # Prometheus serves one certificate to the workstation and to in-cluster clients
  desktop_pki_domains = [
    var.internal_domain, "localhost",
    "kube-prometheus-stack-prometheus.observability.svc.cluster.local",
    "prometheus-operated.observability.svc.cluster.local",
  ]
}

resource "vault_mount" "pki_desktop" {
  path                  = "pki_desktop"
  type                  = "pki"
  max_lease_ttl_seconds = 63072000 # 2y
}

resource "vault_pki_secret_backend_key" "desktop" {
  for_each = toset(var.pki_generations)
  backend  = vault_mount.pki_desktop.path
  type     = "internal"
  key_name = "desktop-g${each.key}"
  key_type = "ec"
  key_bits = 256
}

resource "vault_pki_secret_backend_intermediate_cert_request" "desktop" {
  for_each    = toset(var.pki_generations)
  backend     = vault_mount.pki_desktop.path
  type        = "existing"
  key_ref     = vault_pki_secret_backend_key.desktop[each.key].key_id
  common_name = "data-science-cluster Desktop CA G${each.key}"
}

resource "vault_pki_secret_backend_root_sign_intermediate" "desktop" {
  for_each              = toset(var.pki_generations)
  backend               = vault_mount.pki_root.path
  issuer_ref            = vault_pki_secret_backend_root_cert.root[each.key].issuer_id
  csr                   = vault_pki_secret_backend_intermediate_cert_request.desktop[each.key].csr
  common_name           = "data-science-cluster Desktop CA G${each.key}"
  ttl                   = "63072000"
  permitted_dns_domains = local.desktop_pki_domains
}

# Imports the intermediate, then a copy of its root
resource "vault_pki_secret_backend_intermediate_set_signed" "desktop" {
  for_each    = toset(var.pki_generations)
  backend     = vault_mount.pki_desktop.path
  certificate = vault_pki_secret_backend_root_sign_intermediate.desktop[each.key].certificate_bundle
}

# Removing a generation deletes the issuers it imported
resource "vault_pki_secret_backend_issuer" "desktop" {
  for_each    = toset(var.pki_generations)
  backend     = vault_mount.pki_desktop.path
  issuer_ref  = vault_pki_secret_backend_intermediate_set_signed.desktop[each.key].imported_issuers[0]
  issuer_name = "desktop-g${each.key}"
}

resource "vault_pki_secret_backend_issuer" "desktop_root" {
  for_each    = toset(var.pki_generations)
  backend     = vault_mount.pki_desktop.path
  issuer_ref  = vault_pki_secret_backend_intermediate_set_signed.desktop[each.key].imported_issuers[1]
  issuer_name = "root-g${each.key}"
}

resource "vault_pki_secret_backend_role" "desktop" {
  backend                     = vault_mount.pki_desktop.path
  name                        = "desktop"
  allowed_domains             = local.desktop_pki_domains
  allow_bare_domains          = true
  allow_subdomains            = true
  allow_glob_domains          = false
  allow_wildcard_certificates = true
  allow_ip_sans               = false
  server_flag                 = true
  client_flag                 = false
  require_cn                  = false
  key_type                    = "any"
  ttl                         = 2592000
  max_ttl                     = 2592000
  no_store                    = true # cert-manager stores the certificates
}

# The desktop intermediate for the workstation's trust store
output "desktop_ca" {
  value = vault_pki_secret_backend_root_sign_intermediate.desktop[local.pki_newest_generation].certificate
}

# SPIRE's CA chains to a root of its own, so the bundled roots sign the
# name-constrained intermediates.
resource "vault_mount" "pki_spire" {
  path                  = "pki_spire"
  type                  = "pki"
  max_lease_ttl_seconds = 315360000 #10y
}

resource "vault_pki_secret_backend_key" "spire" {
  for_each = toset(var.pki_generations)
  backend  = vault_mount.pki_spire.path
  type     = "internal"
  key_name = "spire-root-g${each.key}"
  key_type = "ec"
  key_bits = 256
}

resource "vault_pki_secret_backend_root_cert" "spire" {
  for_each    = toset(var.pki_generations)
  backend     = vault_mount.pki_spire.path
  type        = "existing"
  key_ref     = vault_pki_secret_backend_key.spire[each.key].key_id
  common_name = "data-science-cluster SPIRE Root CA G${each.key}"
  ttl         = "315360000"
  issuer_name = "spire-root-g${each.key}"
}

resource "vault_pki_secret_backend_config_issuers" "pki_spire" {
  backend = vault_mount.pki_spire.path
  default = vault_pki_secret_backend_root_cert.spire[local.pki_newest_generation].issuer_id
}

# The newest generation signs cert-manager's certificates and the desktop certificates
resource "vault_pki_secret_backend_config_issuers" "pki" {
  backend = vault_mount.pki_root.path
  default = vault_pki_secret_backend_root_cert.root[local.pki_newest_generation].issuer_id
}

resource "vault_pki_secret_backend_config_issuers" "pki_int" {
  backend = vault_mount.pki_int.path
  default = vault_pki_secret_backend_issuer.int[local.pki_newest_generation].issuer_id
}

resource "vault_pki_secret_backend_config_issuers" "pki_desktop" {
  backend = vault_mount.pki_desktop.path
  default = vault_pki_secret_backend_issuer.desktop[local.pki_newest_generation].issuer_id
}

# trust-manager copies every live root into the cluster's openbao-root-ca Bundle
resource "kubernetes_secret_v1" "openbao_root_cas" {
  metadata {
    name      = "openbao-root-cas"
    namespace = "cert-manager"
  }
  data = {
    "ca.crt" = join("\n", [for generation in var.pki_generations : vault_pki_secret_backend_root_cert.root[generation].certificate])
  }
}

# The intermediates in-cluster clients verify against, beside their roots in
# the openbao-int-ca Bundle
resource "kubernetes_secret_v1" "openbao_int_cas" {
  metadata {
    name      = "openbao-int-cas"
    namespace = "cert-manager"
  }
  data = {
    "ca.crt" = join("\n", [for generation in var.pki_generations : vault_pki_secret_backend_root_sign_intermediate.int_signed[generation].certificate])
  }
}

# The workstation-facing intermediate, for clients that verify a desktop Issuer
resource "kubernetes_secret_v1" "openbao_desktop_cas" {
  metadata {
    name      = "openbao-desktop-cas"
    namespace = "cert-manager"
  }
  data = {
    "ca.crt" = join("\n", [for generation in var.pki_generations : vault_pki_secret_backend_root_sign_intermediate.desktop[generation].certificate])
  }
}

# SPIRE's roots, for OpenBao's cert auth and the rotation gate
resource "kubernetes_secret_v1" "openbao_spire_cas" {
  metadata {
    name      = "openbao-spire-cas"
    namespace = "cert-manager"
  }
  data = {
    "ca.crt" = join("\n", [for generation in var.pki_generations : vault_pki_secret_backend_root_cert.spire[generation].certificate])
  }
}
