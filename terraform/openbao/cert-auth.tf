resource "vault_auth_backend" "cert" {
  type = "cert"
}

resource "vault_policy" "image_build" {
  name   = "image-build-policy"
  policy = <<EOT
path "secret/data/zot-push" { capabilities = ["read"] }
EOT
}

# SVIDs chain to the SPIRE root, apart from the distributed PKI
resource "vault_cert_auth_backend_role" "image_build" {
  backend          = vault_auth_backend.cert.path
  name             = "image-build"
  certificate      = kubernetes_secret_v1.openbao_spire_cas.data["ca.crt"]
  allowed_uri_sans = ["spiffe://${var.spiffe_trust_domain}/ns/tekton-ci/sa/image-build"]
  token_policies   = [vault_policy.image_build.name]
  token_ttl        = 600 # 10m, one build's login
}
