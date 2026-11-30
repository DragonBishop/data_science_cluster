resource "vault_auth_backend" "cert" {
  type = "cert"
}

resource "vault_policy" "image_build" {
  name   = "image-build-policy"
  policy = <<EOT
path "secret/data/zot-push" { capabilities = ["read"] }
EOT
}

# SVIDs chain to the pki root through SPIRE's intermediate
resource "vault_cert_auth_backend_role" "image_build" {
  backend          = vault_auth_backend.cert.path
  name             = "image-build"
  certificate      = vault_pki_secret_backend_root_cert.root.certificate
  allowed_uri_sans = ["spiffe://cluster.internal/ns/tekton-pipelines/sa/image-build"]
  token_policies   = [vault_policy.image_build.name]
  token_ttl        = 600 # 10m, one build's login
}
