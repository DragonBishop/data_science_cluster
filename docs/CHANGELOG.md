## [5.0.0](https://github.com/DragonBishop/data_science_cluster/compare/v4.1.0...v5.0.0) - 2027-01-02

### 🚀 Features

- *(cluster)* Share the kubectl, condition and backup helpers ([8543f57](https://github.com/DragonBishop/data_science_cluster/commit/8543f575108c7b059730327af87a7cbc9e743632))
- *(cluster)* Manage the devcontainer from Python ([078ec9d](https://github.com/DragonBishop/data_science_cluster/commit/078ec9d910576c8bfd6b62676b883a54b3559adf))
- *(host)* [**breaking**] Check readiness, the firewall and client versions from Python ([e42a1a1](https://github.com/DragonBishop/data_science_cluster/commit/e42a1a196380c00e42b3bbceb9bb34650a8b5229))
- *(host)* [**breaking**] Manage the cluster session from Python ([f19cc84](https://github.com/DragonBishop/data_science_cluster/commit/f19cc8412b158c9f05853ae6496baaf5d6f21574))
- *(host)* [**breaking**] Replace teardown and workspace deletion with Python ([b729495](https://github.com/DragonBishop/data_science_cluster/commit/b7294953812103dfceafb4e419622ab82741b5bd))

### 🐛 Bug Fixes

- *(pki)* [**breaking**] Publish the name-constrained intermediates ([b7a4705](https://github.com/DragonBishop/data_science_cluster/commit/b7a470539bbbf1da2c39a9d4ce6f9865a47b406f))
- *(pki)* [**breaking**] Verify the platform services against the intermediates ([fb94be8](https://github.com/DragonBishop/data_science_cluster/commit/fb94be8f307afffdcbd17a98a139e83959143254))
- *(pki)* [**breaking**] Verify the apps against the intermediates ([8a20a34](https://github.com/DragonBishop/data_science_cluster/commit/8a20a34a6b425241d62b22f9643ac2a6622aae97))
- *(pki)* [**breaking**] Refresh both CA bundles during trust rotation ([063fffe](https://github.com/DragonBishop/data_science_cluster/commit/063fffe1a0ce5818af8e5536c58d8a7e2e15c0ac))
- *(pki)* [**breaking**] Root SPIRE apart from the distributed PKI ([ea96a86](https://github.com/DragonBishop/data_science_cluster/commit/ea96a86ff964dacb02385ea457afaa58a413b51a))
- *(ansible)* Bound the wait for the Flux Kustomizations ([ad67f20](https://github.com/DragonBishop/data_science_cluster/commit/ad67f204f1ba3cee03cbc1873faf54a21ba460f8))

### 📚 Documentation

- Document the Python package and its entry points ([a80fce1](https://github.com/DragonBishop/data_science_cluster/commit/a80fce1b2d4b157d75e93f1f464bc4fbb0f4efae))
- Follow the package and test layout ([b88419c](https://github.com/DragonBishop/data_science_cluster/commit/b88419c8af3a7738104975f496365afcfb11a2b7))

### ♻️ Refactor

- Rename files to kebab-case ([5ebe85a](https://github.com/DragonBishop/data_science_cluster/commit/5ebe85aea84d41f851b317e2d3a056b7b273c2ac))
- *(config)* [**breaking**] Read cluster settings in Kustomize patch order ([8bb68ad](https://github.com/DragonBishop/data_science_cluster/commit/8bb68ad2d155ddd49fc0fa998e44a00ae66f9fa7))
- *(cluster)* Group the cluster operations under cluster/ ([67ab205](https://github.com/DragonBishop/data_science_cluster/commit/67ab2054ab812252fd5704c15f6b5395a9f19a3b))
- *(prefect)* Group the flow operations under prefect/ ([f3a4fbc](https://github.com/DragonBishop/data_science_cluster/commit/f3a4fbcba9cdb5142437c0d37fea19f4d82ccd2e))
- *(bash)* [**breaking**] Retire the shared configuration loader ([4c43653](https://github.com/DragonBishop/data_science_cluster/commit/4c436536c7cfaa9a8db1cbadc23db7de2e85de1e))
- Give every program a main() to call ([df8e2ba](https://github.com/DragonBishop/data_science_cluster/commit/df8e2ba3cd439cae13c097d48875bc80185ba1c9))

### 🧪 Testing

- *(python)* [**breaking**] Cover the package's own modules with pytest ([73da909](https://github.com/DragonBishop/data_science_cluster/commit/73da909f386b4d7376aefbe8743a16f404111915))
- *(cluster)* [**breaking**] Cover the rendered manifests with pytest ([f444fc6](https://github.com/DragonBishop/data_science_cluster/commit/f444fc6c2845b34c13a5afc474c2617ca6579eb6))
- *(cluster)* [**breaking**] Cover the cluster operations with pytest ([97075f7](https://github.com/DragonBishop/data_science_cluster/commit/97075f76e5600278afdc5f6e64d30abb23f9f613))
- *(host)* [**breaking**] Cover the firewall and the cluster session with pytest ([23361b3](https://github.com/DragonBishop/data_science_cluster/commit/23361b3c01a8a01711c63f4d508a0e4b9d066eba))
- *(host)* [**breaking**] Cover preflight, kubeconfig and storage with pytest ([1c61809](https://github.com/DragonBishop/data_science_cluster/commit/1c61809af43d692bd9fd5b3d3e89fd30311e4c65))
- *(prefect)* [**breaking**] Cover the flow helpers with pytest ([f4bef23](https://github.com/DragonBishop/data_science_cluster/commit/f4bef23c711ac74b577f67bac2f534721913a5e9))
- *(bash)* [**breaking**] Retire the Bats suite pytest replaces ([7df46ed](https://github.com/DragonBishop/data_science_cluster/commit/7df46edb63511ad5ce70c530358cc52c80f82305))
- *(bash)* [**breaking**] Cover the two remaining scripts with Bats ([da4dd27](https://github.com/DragonBishop/data_science_cluster/commit/da4dd27fe37265e077c51f0b75db1c7afd16e490))
- *(integration)* Check retained SeaweedFS storage ([e122185](https://github.com/DragonBishop/data_science_cluster/commit/e122185955d2327634147dd7c0f02c242dc20b23))

### 📦 Dependencies

- *(deps)* Update cluster components ([59b1122](https://github.com/DragonBishop/data_science_cluster/commit/59b11226bfe6c28e2d2e13a0b9da1c1e5ff212ff))
  - `alpine/k8s` 1.37.4 → 1.38.0
  - `cert-manager` v1.21.3 → v1.22.0
  - `cilium` 1.20.5 → 1.20.6
  - `seaweedfs/seaweedfs` 4.58 → 4.59
  - `kube-prometheus-stack` 96.3.1 → 96.9.5
  - `openbao` 0.30.8 → 0.30.9
  - `openbao/openbao` 2.7.3 → 2.7.4
  - `seaweedfs` 4.58.0 → 4.59.0
  - `spire` 0.31.1 → 0.31.2
- *(deps)* Update tooling ([ff9969e](https://github.com/DragonBishop/data_science_cluster/commit/ff9969e135dd304f11871af65787449c1382cfd4))
  - `actions/create-github-app-token` v3.4.0 → v3.5.0
  - `opentofu/opentofu` 1.13.11 → 1.13.13
  - `rvben/rumdl` 0.4.2 → 0.4.4
  - `astral-sh/ruff-pre-commit` v0.17.7 → v0.17.8
  - `googleapis/release-please-action` v5.0.3 → v5.0.4
  - `renovate/renovate` 45.39.1 → 45.49.12
  - `rvben/rumdl-pre-commit` v0.4.2 → v0.4.4
  - `semgrep/semgrep` 1.189.0 → 1.190.0
- *(deps)* Lock file maintenance ([d57ac6a](https://github.com/DragonBishop/data_science_cluster/commit/d57ac6aab1e9327f79d37b44393d13df26130a12))
  - `boto3` 1.45.1 → 1.45.8
  - `botocore` 1.45.1 → 1.45.8
  - `bracex` 3.3 → 3.4
  - `cachetools` 7.3.6 → 8.0.5
  - `croniter` 8.0.0 → 8.0.1
  - `cryptography` 50.0.2 → 51.0.1
  - `cyclopts` 5.7.6 → 5.10.0
  - `databricks-sdk` 0.177.0 → 0.180.0
  - `dbt-protos` 1.0.615 → 1.0.658
  - `debugpy` 1.8.22 → 1.8.23
  - `dlt` 1.33.0 → 1.34.0
  - `filelock` 4.6.1 → 4.7.0
  - `griffe` 2.4.1 → 2.5.0
  - `griffecli` 2.4.1 → 2.5.0
  - `griffelib` 2.4.1 → 2.5.0
  - `gunicorn` 26.2.0 → 27.0.1
  - `hyperframe` 6.1.0 → 6.2.1
  - `jsonpointer` 3.12 → 3.13
  - `markdown` 3.11.4 → 3.11.5
  - `mlflow` 3.18.1 → 3.19.0
  - `mlflow-skinny` 3.18.1 → 3.19.0
  - `mlflow-tracing` 3.18.1 → 3.19.0
  - `opentelemetry-api` 1.46.1 → 1.46.2
  - `opentelemetry-proto` 1.46.1 → 1.46.2
  - `opentelemetry-sdk` 1.46.1 → 1.46.2
  - `opentelemetry-semantic-conventions` 0.67b1 → 0.67b2
  - `parsedatetime` 2.6 → 2.7
  - `platformdirs` 4.15.1 → 4.16.0
  - `prefect` 3.9.8 → 3.9.9
  - `prek` 0.6.1 → 0.6.2
  - `psycopg` 3.3.10 → 3.3.11
  - `psycopg-binary` 3.3.10 → 3.3.11
  - `pydocket` 0.36.1 → 0.36.3
  - `pygments` 2.21.0 → 2.21.1
  - `python-multipart` 0.0.34 → 0.0.37
  - `regex` 2026.12.10 → 2026.12.23
  - `rpds-py` 2026.9.1 → 2026.12.2
  - `ruff` 0.17.7 → 0.17.8
  - `s3transfer` 0.19.4 → 0.19.5
  - `snowplow-tracker` 1.1.0 → 1.1.1
  - `sqlglot` 30.40.0 → 30.41.0
  - `starlette` 1.10.0 → 1.11.2
  - `typer` 0.29.3 → 0.29.5
  - `wcmatch` 13.0.1 → 13.0.2
  - `whenever` 0.11.0 → 0.11.1
- *(deps)* Keep the mise tools on their chart's releases ([c8d246a](https://github.com/DragonBishop/data_science_cluster/commit/c8d246a5c4385f32143986f943a5a0011beca7f9))

### ⚙️ Miscellaneous Tasks

- Run the Python and Bash suites in the unit job ([fa559ad](https://github.com/DragonBishop/data_science_cluster/commit/fa559ad68684f93a13a7af3469a2a2ca3ef1eddf))
- Regroup the project dependencies around the new packages ([2201dd5](https://github.com/DragonBishop/data_science_cluster/commit/2201dd56235e87c703b8cfc3e4c7f8247220c516))
- *(images)* Install the CLIs from mise's tools table ([43e12e8](https://github.com/DragonBishop/data_science_cluster/commit/43e12e83c07602bd86fbc7dd1e254304faac374c))
- *(devcontainer)* Install the CLIs from mise's tools table ([3995ce7](https://github.com/DragonBishop/data_science_cluster/commit/3995ce75674a916919e5a8930b13f1cf9bb5c006))
- Keep runner loopback DNS out of the cluster VMs ([2e9e74f](https://github.com/DragonBishop/data_science_cluster/commit/2e9e74f16d351a9c6599991b1bea0a250d62ec33))

## [4.1.0](https://github.com/DragonBishop/data_science_cluster/compare/v4.0.0...v4.1.0) - 2026-12-23

### 🚀 Features

- *(prefect)* Manage work pools and render isolated Jobs ([7951fa9](https://github.com/DragonBishop/data_science_cluster/commit/7951fa9e98f0909dbe64b1147fe4a0849a614d98))
- *(flows)* Publish pinned project revisions to Prefect ([d07053a](https://github.com/DragonBishop/data_science_cluster/commit/d07053aaab048095db6df7dc5f210aaf59655b6f))
- *(runtime)* Run ETL and ML checks with mounted credentials ([7dc4911](https://github.com/DragonBishop/data_science_cluster/commit/7dc4911636d402705debeca4d0bf3ec9a91a2cf6))
- *(openbao)* Separate worker and run credentials ([e8b8fa1](https://github.com/DragonBishop/data_science_cluster/commit/e8b8fa1d9436ad980c6ff316b999aa8377d15237))
- *(kubernetes)* Scope run identities and Job admission by module ([3b86c32](https://github.com/DragonBishop/data_science_cluster/commit/3b86c329ae25d9202e015fbe6a5e16c184741554))
- *(kubernetes)* Deploy workers with a generated template ConfigMap ([744d547](https://github.com/DragonBishop/data_science_cluster/commit/744d547b40b6d435d2d6d91a0797b06675c77a02))
- *(modules)* Share Prefect and drain Jobs before shutdown ([a836234](https://github.com/DragonBishop/data_science_cluster/commit/a836234daa909a86d741025f164442e12321f348))
- *(prefect)* Install locked project dependencies per run ([727b268](https://github.com/DragonBishop/data_science_cluster/commit/727b26854efcf46dc721361eb29bf21fec049ef2))
- *(prefect)* Provision and rotate the shared administrator password ([67ab5dc](https://github.com/DragonBishop/data_science_cluster/commit/67ab5dcf9b69af4545c8cd14f6e61d8590159b28))
- *(tekton)* Build two images concurrently and tune webhook readiness and scaling ([c3ad347](https://github.com/DragonBishop/data_science_cluster/commit/c3ad347b2bf1c315843325e29ad12f3666b36cde))
- *(cluster)* Check project releases with the worker dependency installer ([4c4a69a](https://github.com/DragonBishop/data_science_cluster/commit/4c4a69ae889bea01889d4f1033cabd789438e517))

### 🐛 Bug Fixes

- *(flows)* Respect uv lock cutoffs and import packages from src ([092bb9a](https://github.com/DragonBishop/data_science_cluster/commit/092bb9a69fe9789c68a04b3891746af7ac12a0dc))
- *(mise)* Load cluster settings without Python during lock regeneration ([894a997](https://github.com/DragonBishop/data_science_cluster/commit/894a99774c84176dbcc40ae81d1a32c474bd86f1))

### 📚 Documentation

- *(flows)* Document shared workers, access and project releases ([5786589](https://github.com/DragonBishop/data_science_cluster/commit/57865894ab82bcdb2e207a7d32f64c09c64e6894))

### ♻️ Refactor

- *(tekton)* Drop obsolete module roles and test settings ([26727dc](https://github.com/DragonBishop/data_science_cluster/commit/26727dc9c9fbc8a8beeff987c8dcc482e5c77f0a))
- Read lock version changes from a single git diff ([c84823c](https://github.com/DragonBishop/data_science_cluster/commit/c84823c4f8ebdefa74065ac6a17a4bfb2c2217bc))

### 🧪 Testing

- *(prefect)* Exercise publishing and worker dispatch in CI ([e83119f](https://github.com/DragonBishop/data_science_cluster/commit/e83119f9dc4612f87819209f24ddb312902becc3))
- *(kubernetes)* Verify worker templates and run permissions ([f18bdca](https://github.com/DragonBishop/data_science_cluster/commit/f18bdca6cc1850082a3c57142ee4c41c7131ea7e))
- *(prefect)* Cover password rollout safeguards and recovery ([b11ac34](https://github.com/DragonBishop/data_science_cluster/commit/b11ac3457f5c50caa446038e48848ba071b78523))
- *(openbao)* Check grants, stored credentials and login revocation ([6ea5354](https://github.com/DragonBishop/data_science_cluster/commit/6ea535420d9c5bb1a2910a11a63796d78bb504ac))

### 📦 Dependencies

- *(deps)* Update cluster components ([b148a35](https://github.com/DragonBishop/data_science_cluster/commit/b148a35c48c88c7e456d149522694c8764e70fc7))
  - `alloy` 1.16.1 → 1.17.0
  - `alpine/k8s` 1.37.3 → 1.37.4
  - `seaweedfs/seaweedfs` 4.57 → 4.58
  - `kube-prometheus-stack` 96.2.1 → 96.3.1
  - `seaweedfs` 4.57.0 → 4.58.0
  - `zot` 0.2.0 → 0.2.2
- *(deps)* Update renovate/renovate docker tag to v45.39.1 ([6cc450a](https://github.com/DragonBishop/data_science_cluster/commit/6cc450a440b4597dcb6742e8396169d0909a3cdc))
  - `renovate/renovate` 45.30.1 → 45.39.1
- *(deps)* Lock file maintenance ([7ca8196](https://github.com/DragonBishop/data_science_cluster/commit/7ca8196fa57815998fce78df60cad722129d3f27))
  - `boto3` 1.44.23 → 1.45.1
  - `botocore` 1.44.23 → 1.45.1
  - `bracex` 3.2.4 → 3.3
  - `croniter` 7.0.0 → 8.0.0
  - `cyclopts` 5.7.5 → 5.7.6
  - `databricks-sdk` 0.175.0 → 0.177.0
  - `filelock` 4.5.1 → 4.6.1
  - `google-auth` 2.63.5 → 2.63.7
  - `jsonpatch` 1.48 → 1.49
  - `jsonpath-ng` 1.17.0 → 1.18.0
  - `markdown-it-py` 4.3.0 → 4.4.0
  - `multidict` 7.2.1 → 7.3.0
  - `platformdirs` 4.14.10 → 4.15.1
  - `prometheus-client` 0.26.0 → 0.27.0
  - `pydocket` 0.34.0 → 0.36.1
  - `pyparsing` 3.3.3 → 3.3.4
  - `pyyaml` 6.0.4 → 6.0.5
  - `redis` 8.2.0 → 8.2.1
  - `s3transfer` 0.19.3 → 0.19.4
  - `semver` 3.2.1 → 3.2.2
  - `uncalled-for` 0.6.4 → 0.7.0
  - `urllib3` 2.8.0 → 2.8.1
  - `uvicorn` 0.56.0 → 0.58.0
  - `wcmatch` 13.0 → 13.0.1
- *(deps)* Update kubernetes ([ed1eeb5](https://github.com/DragonBishop/data_science_cluster/commit/ed1eeb5a2607cf206d334234563577ac8552b0ff))
  - `k3s-io/k3s` v1.37.3+k3s1 → v1.37.4+k3s1
  - `kubernetes/kubernetes` v1.37.4 → v1.38.0

### ⚙️ Miscellaneous Tasks

- *(template)* Update to python-copier-template-ds v2.8.0 ([eb19b5a](https://github.com/DragonBishop/data_science_cluster/commit/eb19b5ac151eef70281f98f7b67788e9f6405b97))
- Record lock file version changes for the changelog ([70b21fe](https://github.com/DragonBishop/data_science_cluster/commit/70b21fefa616d96b7c394fbd9af2b366e50e0f83))
- Derive lock updates directly in git-cliff during release ([1aaf617](https://github.com/DragonBishop/data_science_cluster/commit/1aaf61788cdcb9e8b5a5445fa4fdf56b5cc2c30e))
- Handle legacy lock refreshes and ignore newly added packages ([0e1aef4](https://github.com/DragonBishop/data_science_cluster/commit/0e1aef47c36313c84db9c7a8b1e6ced54393090f))

## [4.0.0](https://github.com/DragonBishop/data_science_cluster/compare/v3.7.0...v4.0.0) - 2026-12-19

### 🚀 Features

- *(databases)* Add storage for the flows and ML modules ([85682f8](https://github.com/DragonBishop/data_science_cluster/commit/85682f83ba9a64b68c4799b5335fc849bf88cd4d))
- *(openbao)* Issue logins for the flows and ML modules ([db78a54](https://github.com/DragonBishop/data_science_cluster/commit/db78a54c586c1a80821a6de878a2dd2b49d12256))
- *(devcontainer)* Log in to data_science ([aec86c4](https://github.com/DragonBishop/data_science_cluster/commit/aec86c4435c07f5f432c3a18b9ad5529c03df6f1))
- *(modules)* Turn the flows and ML modules on and off ([01eb823](https://github.com/DragonBishop/data_science_cluster/commit/01eb8234c546f530a2d089bf477af7b25bf9c918))
- *(flows)* Deploy the Prefect server with Flux ([63a5129](https://github.com/DragonBishop/data_science_cluster/commit/63a5129dbca585f91c9fdfac05af7e71f32b38db))
- *(flows)* Run and test ETL/ELT data flows ([a4589a2](https://github.com/DragonBishop/data_science_cluster/commit/a4589a25b5c4b8213d7f8daeb9ea63da06a1f8a3))
- *(tekton)* Render manifests with each Kustomization's own substitute values ([3b5de33](https://github.com/DragonBishop/data_science_cluster/commit/3b5de33c3c80efece2edc48405f6fd4920dcec06))
- *(images)* Build an MLflow image for the server, served models and the ML test ([e3be506](https://github.com/DragonBishop/data_science_cluster/commit/e3be506ad1bcf1e8421c472958a685672dede1a0))
- *(ml)* Run an MLflow tracking server in the ml module ([703fdb6](https://github.com/DragonBishop/data_science_cluster/commit/703fdb6a13f9d68a9e1c126907eb9edfdf7c113c))
- *(ansible)* Resolve MLflow's hostname to the Gateway ([fa6228c](https://github.com/DragonBishop/data_science_cluster/commit/fa6228cb4fafa67d6f1bd384372b1a60bbf1e069))
- *(ml)* Add a base for serving MLflow models ([8f96791](https://github.com/DragonBishop/data_science_cluster/commit/8f96791bdf46707b51e2f498be5d9e794607ecdc))
- *(ml)* Add the ml namespace login and network policy ([3b45769](https://github.com/DragonBishop/data_science_cluster/commit/3b457698fd8f65fd8be19ad6999a40d168221dd6))
- *(devcontainer)* Log the cluster devcontainer in to MLflow ([f8881e6](https://github.com/DragonBishop/data_science_cluster/commit/f8881e600757d134ab8e185e20796331dd614e95))
- *(image-build)* [**breaking**] Start first builds by hand and rebuild images after a merge ([53eb734](https://github.com/DragonBishop/data_science_cluster/commit/53eb73499bf92696472e19570f48360fec2db845))
- *(modules)* Test the flows and ML modules with Tekton Pipelines ([0bfea2e](https://github.com/DragonBishop/data_science_cluster/commit/0bfea2eb1bb8390137528bb6b9518f144547e936))

### 🐛 Bug Fixes

- *(devcontainer)* [**breaking**] Restrict database access and protect the workspace ([2212e3b](https://github.com/DragonBishop/data_science_cluster/commit/2212e3b532f63cff12f896690e5970e3db12572c))
- *(k3s)* Allow rootless Buildah's mounts in containerd's AppArmor profile ([b03aeac](https://github.com/DragonBishop/data_science_cluster/commit/b03aeac138ca74d36c949d167c2fa5e0f13ee7ea))
- *(images)* Tag images that copy files from another image ([ddcef9b](https://github.com/DragonBishop/data_science_cluster/commit/ddcef9b83fb122598faec86a68076066181be86d))
- *(uninstall)* Run weed from a copy the SeaweedFS data's owner can execute ([41016a8](https://github.com/DragonBishop/data_science_cluster/commit/41016a813b45e070cedc6d6a1dfba5df14262c25))
- *(devcontainer)* [**breaking**] Separate workspace deletion from stop ([88cc5f8](https://github.com/DragonBishop/data_science_cluster/commit/88cc5f85ad3d59e84958c84fb30a6ab30d335b5f))
- *(teardown)* Check retained SeaweedFS storage before removing k3s ([2e6eb3e](https://github.com/DragonBishop/data_science_cluster/commit/2e6eb3e3a0a10941aa6c0acccdf81a9d708bddb7))
- *(backups)* Resume only schedules paused by shutdown ([3c8c398](https://github.com/DragonBishop/data_science_cluster/commit/3c8c3986908514b655567388c51b5aafb512fc8a))
- *(backups)* Detect missing and stale primary backups ([bb27aad](https://github.com/DragonBishop/data_science_cluster/commit/bb27aadf8a9273fade46e2eccc03ace81aa43e46))
- *(openbao)* Retire only the replaced KMIP credential ([0486a95](https://github.com/DragonBishop/data_science_cluster/commit/0486a95444b4333dcae6267d9d2171944d24ad73))
- *(ml)* Isolate registry downloads from model serving ([b6df764](https://github.com/DragonBishop/data_science_cluster/commit/b6df7640b0111ca2664c301d6cbce9fa704c0c52))
- *(modules)* Wait for all members and remove retired models ([7134174](https://github.com/DragonBishop/data_science_cluster/commit/7134174d595184bf6289dafae7dbd123bd1067bb))
- *(tekton)* Bound the wait for PipelineRun results ([e02f60f](https://github.com/DragonBishop/data_science_cluster/commit/e02f60f40263985f758021948e0e69c69336c387))
- *(images)* Repair incomplete publication on retries and rollbacks ([a5431cc](https://github.com/DragonBishop/data_science_cluster/commit/a5431cc45a44220c929cf70b5e773d7159036ed5))
- *(image-build)* Block images only on critical vulnerabilities ([2b07475](https://github.com/DragonBishop/data_science_cluster/commit/2b07475876be7cd0f92df53ee04c0700e299d0cd))
- *(start)* Recreate pods that lost their credentials in a reboot ([187f536](https://github.com/DragonBishop/data_science_cluster/commit/187f53607edfd132000295f1db8106a606ef473c))

### 📚 Documentation

- Describe the module commands and the devcontainer's database login ([b9e69b3](https://github.com/DragonBishop/data_science_cluster/commit/b9e69b3439196dbc3da197bfb78eb9ac7b6e707a))
- Explain how to run ETL/ELT data flows ([a00223e](https://github.com/DragonBishop/data_science_cluster/commit/a00223e3faf3777bebd3826dea80a91d8ea8ed7a))
- Install the CLIs with mise ([defec05](https://github.com/DragonBishop/data_science_cluster/commit/defec051c92d952920cb5e2f2081841b7680b68e))
- Name the mise tasks ([9c0f833](https://github.com/DragonBishop/data_science_cluster/commit/9c0f833b92a23de254ea7971dac68964df3a8632))
- Explain the ML module ([3d93365](https://github.com/DragonBishop/data_science_cluster/commit/3d9336501243776af1cb45e76794a6fe69bfcc15))
- Explain the Trivy scans ([e435181](https://github.com/DragonBishop/data_science_cluster/commit/e435181113d203c7c1db3c831db558663e221928))
- Describe the role and script layout ([b9bac3a](https://github.com/DragonBishop/data_science_cluster/commit/b9bac3a1c2b6d6c1e42cf942ecdc4556de8e6b75))

### ♻️ Refactor

- *(openbao)* Split the KMIP rotation into smaller steps ([d541465](https://github.com/DragonBishop/data_science_cluster/commit/d541465aead7e8a2849ef2770b10d11ee9a84c20))
- *(ansible)* Keep Helm values in group_vars ([160481c](https://github.com/DragonBishop/data_science_cluster/commit/160481c35f920ac87415085f895c30927a44b7e1))
- *(tekton)* Start PipelineRuns from Python ([2e65a6c](https://github.com/DragonBishop/data_science_cluster/commit/2e65a6caa13486c412d63b61f6657d5fac37c6e1))
- *(ansible)* Flatten the roles ([d9f8d28](https://github.com/DragonBishop/data_science_cluster/commit/d9f8d2800f6cc5d4aec030db683ac401f7676207))
- *(bash)* Keep shared functions in src/bash/lib ([d8453a8](https://github.com/DragonBishop/data_science_cluster/commit/d8453a8a34e2b76170c3ae708126e00e7f6aaabc))
- *(mise)* Pass cluster-config values to the tasks ([f3bdc40](https://github.com/DragonBishop/data_science_cluster/commit/f3bdc408da1e3f2b8d8f7c8742995ac37e749666))

### 🧪 Testing

- *(manifests)* Render each Flux Kustomization with its own values ([77c551a](https://github.com/DragonBishop/data_science_cluster/commit/77c551af2407a6610d5f350c562a0f10832ac63b))

### 📦 Dependencies

- *(deps)* Add an mlflow dependency group ([60c8f5e](https://github.com/DragonBishop/data_science_cluster/commit/60c8f5ea3e7c62546a8a7f75f383b6a5061db9a4))
- *(deps)* Update CloudNativePG, uv and gh ([8553fa3](https://github.com/DragonBishop/data_science_cluster/commit/8553fa3360f372f64aea5f5d9e6cfd8069ac1b3e))
- *(deps)* Lock file maintenance ([a201ed2](https://github.com/DragonBishop/data_science_cluster/commit/a201ed20e231cd9ad9ed0100245ce93ecbed04a4))
  - `ansible-core` 2.22.0 → 2.22.1
  - `black` 26.10.1 → 26.12.0
  - `coverage` 7.17.5 → 7.18.0
  - `cyclopts` 5.7.4 → 5.7.5
  - `filelock` 4.3.2 → 4.5.1
  - `geopandas` 1.2.0 → 1.2.1
  - `huey` 3.5.4 → 3.5.5
  - `idna` 3.20 → 3.22
  - `ipython-pygments-lexers` 1.1.1 → 1.2.0
  - `jedi` 0.20.1 → 0.20.2
  - `molecule` 26.11.1 → 26.12.0
  - `pandas` 3.1.1 → 3.1.2
  - `parso` 0.8.7 → 0.8.8
  - `pgiscluster` 0.5.1 → 0.6.0
  - `platformdirs` 4.14.9 → 4.14.10
  - `prek` 0.6.0 → 0.6.1
  - `psycopg` 3.3.9 → 3.3.10
  - `psycopg-binary` 3.3.9 → 3.3.10
  - `pydocket` 0.33.2 → 0.34.0
  - `ruff` 0.17.6 → 0.17.7
  - `sqlalchemy` 2.1.9 → 2.1.10
  - `tornado` 6.6.1 → 6.6.2
  - `wcmatch` 12.0.4 → 13.0
  - `wcwidth` 0.9.5 → 0.9.6
- *(deps)* Update tooling ([a3edf4c](https://github.com/DragonBishop/data_science_cluster/commit/a3edf4cf55edb6322b39d6f2b9660d0958d0195f))
  - `astral-sh/ruff-pre-commit` v0.17.6 → v0.17.7
  - `googleapis/release-please-action` v5.0.1 → v5.0.2
  - `renovate/renovate` 45.25.3 → 45.30.1
  - `rvben/rumdl-pre-commit` v0.4.1 → v0.4.2
- *(deps)* Update cluster components ([93fc9cf](https://github.com/DragonBishop/data_science_cluster/commit/93fc9cf10ed4c95af9e4c2f448cedd87ac8de968))
  - `alloy` 1.16.0 → 1.16.1
  - `kube-prometheus-stack` 94.6.0 → 96.2.1
  - `tektoncd/operator` 0.82.1 → 0.82.2
  - `tektoncd/operator` v0.82.1 → v0.82.2
- *(deps)* Update flux to v2.10.2 ([07e9010](https://github.com/DragonBishop/data_science_cluster/commit/07e90108d5f6554c87117875df1d47a232475c50))
  - `fluxcd/flux2` 2.10.1 → 2.10.2
  - `fluxcd/flux2` v2.10.1 → v2.10.2

### ⚙️ Miscellaneous Tasks

- *(python)* Move to Python 3.14 and add ETL/ELT and dbt tools ([5a6203f](https://github.com/DragonBishop/data_science_cluster/commit/5a6203f18d83e73d140b8e1b67fffaf87af2fb93))
- Run unit, integration and e2e tests in tests.yml ([c4f0f15](https://github.com/DragonBishop/data_science_cluster/commit/c4f0f15ed68ea6470132e413c6050e532f526b3b))
- [**breaking**] Replace just with mise tasks ([b3343ef](https://github.com/DragonBishop/data_science_cluster/commit/b3343ef591d5fe2a36c1f7a0b3cb9affe9fe5932))
- Install the host and devcontainer CLIs from mise's tools table ([5dd8126](https://github.com/DragonBishop/data_science_cluster/commit/5dd8126adfe4df7e198513644bc7b5d480dcdf61))
- Gate cluster bootstrap on all pull request checks ([31d833b](https://github.com/DragonBishop/data_science_cluster/commit/31d833b9f88fa8a34a57f48461aee84df64796ab))
- Run the Bats tests only in GitHub Actions ([bebca63](https://github.com/DragonBishop/data_science_cluster/commit/bebca63fd56fffd6fe873129252bf19ba70208f8))
- *(e2e)* Build one image and test the flows module on Ubuntu ([f561848](https://github.com/DragonBishop/data_science_cluster/commit/f561848c8ce2686f5fa64bd315627bfc64230f67))
- *(template)* Update to python-copier-template-ds v2.7.0 ([1d9c1f9](https://github.com/DragonBishop/data_science_cluster/commit/1d9c1f9b4f6cbc4c2ad8e956fd2c8f81f02d4bb6))

## [3.7.0](https://github.com/DragonBishop/data_science_cluster/compare/v3.6.0...v3.7.0) - 2026-12-17

### 🚀 Features

- *(devcontainer)* Install the OVHcloud KMS CLI on the host ([142ca06](https://github.com/DragonBishop/data_science_cluster/commit/142ca069830955f6391a3dc2fba63f70e21288eb))
- *(tekton)* Build every image from an images/<name>/ folder ([7ca44ce](https://github.com/DragonBishop/data_science_cluster/commit/7ca44ce608adcfacf4e2606f6660d7cf7726cd1b))
- *(openbao)* Unseal through OVHcloud KMS over KMIP ([dd5a23a](https://github.com/DragonBishop/data_science_cluster/commit/dd5a23a2346cd9378ddb9487c1afa268d0728999))

### 🐛 Bug Fixes

- *(tekton)* Update image-build dependencies to ensure successful container build. ([c6965c3](https://github.com/DragonBishop/data_science_cluster/commit/c6965c3833061c9398f24d650f6217a1055c71c3))
- *(tekton)* Start image-build after Flux applies tekton-ci ([e0be56f](https://github.com/DragonBishop/data_science_cluster/commit/e0be56f9492fa5f5e66095b9e660d3eef8632f08))
- *(firewall)* Find the Cilium rules ufw lists ([bcc824f](https://github.com/DragonBishop/data_science_cluster/commit/bcc824f17ec0227d144dfaae967230a4bd758cfb))
- *(uninstall)* Clean up S3 users when SeaweedFS is kept ([79333b4](https://github.com/DragonBishop/data_science_cluster/commit/79333b4e62dfcae634654e9359c61d553220e054))
- *(ansible)* Install collections into the shared folder ([5f4df46](https://github.com/DragonBishop/data_science_cluster/commit/5f4df46d66ab0508b209592d025cbde3134eab55))
- *(images)* Pass the image vulnerability scan ([798e612](https://github.com/DragonBishop/data_science_cluster/commit/798e6123193ef86f421896545f48cd69c699d1c8))
- *(tekton)* Reserve less memory for image-build ([66c23f0](https://github.com/DragonBishop/data_science_cluster/commit/66c23f03b021f93aeaca1b594d677794260f7d5c))
- *(observability)* Retry a failed kube-prometheus-stack install ([84a7296](https://github.com/DragonBishop/data_science_cluster/commit/84a729628e88d116f6eb1fa65bb36feb2d44a90f))

### 📚 Documentation

- Describe the new scripts, tests and config locations ([9655a01](https://github.com/DragonBishop/data_science_cluster/commit/9655a01822172e14bd373d00838563cc3b0e8ca0))

### ♻️ Refactor

- *(images)* Tag images by the files they copy ([f31f2a0](https://github.com/DragonBishop/data_science_cluster/commit/f31f2a022eb790cc1515cd1dff7246e5bfc880f7))
- *(openbao)* Simplify the KMIP rotation and test it ([c22c5aa](https://github.com/DragonBishop/data_science_cluster/commit/c22c5aa2c43d1a51aa1ca7c689a37bcbe863f296))
- *(status)* Rewrite status in Python ([f6aa39f](https://github.com/DragonBishop/data_science_cluster/commit/f6aa39f9a0a93049d8ef167d18f47754ef45b752))
- *(preflight)* Split preflight.sh into smaller scripts ([28409fa](https://github.com/DragonBishop/data_science_cluster/commit/28409faf70bc89e8ead958c61c3319a3511b172a))
- *(firewall)* Simplify setup-firewall.sh ([9e0012b](https://github.com/DragonBishop/data_science_cluster/commit/9e0012bc4029c87d8f2633353e7c856554472211))
- *(dump)* Simplify dump.sh ([4ffcef2](https://github.com/DragonBishop/data_science_cluster/commit/4ffcef2e13793193bc5d43d1e2bb7c3fcec7505e))
- *(changelog)* Simplify cliff.toml ([d17bbe6](https://github.com/DragonBishop/data_science_cluster/commit/d17bbe67e98bc93a75f89d04c068063ef312ee65))
- *(tekton)* Keep .trivyignore.yaml beside the tasks that read it ([adebcee](https://github.com/DragonBishop/data_science_cluster/commit/adebceec5655847b7579fb2a4b450d1eec3564ed))

### 🧪 Testing

- *(bats)* Read the bootstrap Job's script with Python ([5e25e77](https://github.com/DragonBishop/data_science_cluster/commit/5e25e779f71ace9b1dacd8a7eb1c214bc94b7a9d))
- *(pytest)* Move the suite to tests/python ([92a81ad](https://github.com/DragonBishop/data_science_cluster/commit/92a81adbb7fa6b5865bdc506c286897e204ca947))
- *(devcontainer)* Cover the Pod and its workspace ([ed02472](https://github.com/DragonBishop/data_science_cluster/commit/ed02472aceb53338dfaf5c5537a87ea499e1cf83))
- *(tekton)* Cover tekton-run.sh ([576ae8a](https://github.com/DragonBishop/data_science_cluster/commit/576ae8abaa6aed40f87e838d0233590f71ee5eff))

### 📦 Dependencies

- *(deps)* Update cluster components ([8a1353a](https://github.com/DragonBishop/data_science_cluster/commit/8a1353a15ef1bf9ad7161a72461c90f82534adae))
  - `ghostunnel/ghostunnel` v1.11.5 → v1.12.0
  - `kube-prometheus-stack` 94.5.0 → 94.6.0
  - `seaweedfs` 4.56.0 → 4.57.0
  - `zot` 0.1.137 → 0.2.0
- *(deps)* Update tooling ([488ec72](https://github.com/DragonBishop/data_science_cluster/commit/488ec723f7c8c58201928479698097a92c82b632))
  - `googleapis/release-please-action` v5.0.0 → v5.0.1
  - `helm/helm` v4.3.2 → v4.3.3
  - `lima-vm/lima` v2.3.0 → v2.3.1
  - `renovate/renovate` 45.16.1 → 45.25.3
  - `rvben/rumdl-pre-commit` v0.3.11 → v0.4.1
  - `semgrep/semgrep` 1.188.0 → 1.189.0
  - `hashicorp/vault` 5.12.0 → 5.14.0

### ⚙️ Miscellaneous Tasks

- *(template)* Update to python-copier-template-ds v2.6.0 ([9903615](https://github.com/DragonBishop/data_science_cluster/commit/99036159982b833284eebfce5f24065fde2d297a))
- Keep the release and Renovate configs in .github ([baa4765](https://github.com/DragonBishop/data_science_cluster/commit/baa47652b17e7685c79239f08030eda842c91f13))

## [3.6.0](https://github.com/DragonBishop/data_science_cluster/compare/v3.5.0...v3.6.0) - 2026-12-13

### 🚀 Features

- *(database)* Add a dump option for the repository's .local folder ([edd4b03](https://github.com/DragonBishop/data_science_cluster/commit/edd4b034621aa6cf2b6bd3f26822c908e971ebdc))
- *(image-build)* Check sources and scan images with more tools ([41452cb](https://github.com/DragonBishop/data_science_cluster/commit/41452cb4598455e5f6e767b8c1bd58dddba8784b))
- *(tetragon)* Monitor credential access, host writes, privilege changes and shells ([d82a65b](https://github.com/DragonBishop/data_science_cluster/commit/d82a65ba80dab33d335084a7fa8c7b806bb34194))

### 📚 Documentation

- Update the pytest descriptions ([340f969](https://github.com/DragonBishop/data_science_cluster/commit/340f969e5b2df6a07b9273a875a09dd7ebf3f0f5))
- Describe the test layout, e2e workflows, dump option and image-build checks ([b0a71e9](https://github.com/DragonBishop/data_science_cluster/commit/b0a71e9d2dcd1ccc0e7e6622ce080ff2b52e62d4))
- *(tetragon)* Describe runtime coverage, permissions and verification ([934d056](https://github.com/DragonBishop/data_science_cluster/commit/934d056da473a8b9db8682d94401876ecdf0090e))

### ♻️ Refactor

- *(cluster-config)* Move Zot, Cilium, replica and step timeout values into cluster-config ([63a625c](https://github.com/DragonBishop/data_science_cluster/commit/63a625cfd41d36417aa63129519552380d6702a9))
- *(cluster-config)* Read the SPIFFE trust domain from SPIFFE_TRUST_DOMAIN ([6284ccc](https://github.com/DragonBishop/data_science_cluster/commit/6284cccea4ba25bdff568cbeaa2ff960c3f9db32))
- *(flux)* Read HelmRelease and chart source intervals from cluster-config ([ec8662a](https://github.com/DragonBishop/data_science_cluster/commit/ec8662a035547abf4bf475300eefe6194eff23bb))
- *(tetragon)* Share metrics settings and Ghostunnel configuration ([36e71cc](https://github.com/DragonBishop/data_science_cluster/commit/36e71cc2185a0ba1e905c1799fdb4439d7d94baf))

### 🧪 Testing

- Expand network policy and OpenBao credential tests ([3b90cc4](https://github.com/DragonBishop/data_science_cluster/commit/3b90cc4bc090dc1d93fce3048f16d0fb3760f514))
- *(molecule)* Check that every group_vars variable routes to cluster-config ([87e26be](https://github.com/DragonBishop/data_science_cluster/commit/87e26bec67ff8b90fca692e09f9966ce9d5895de))
- *(molecule)* Render the Cilium and SPIRE charts with their role values ([ab6b8ec](https://github.com/DragonBishop/data_science_cluster/commit/ab6b8ec2ed1dca005ef3e7d3b82a6ce848ef990a))
- *(molecule)* Upgrade k3s from an older version ([213f600](https://github.com/DragonBishop/data_science_cluster/commit/213f600de36e2cdc56e71459eaed31bb96cf3a04))
- *(molecule)* Leave declined workstation trust out of the host stores ([486c056](https://github.com/DragonBishop/data_science_cluster/commit/486c05691694addfa94a31d99dbef237b592db3d))
- *(molecule)* Replace a stale desktop CA on the workstation ([3220c2c](https://github.com/DragonBishop/data_science_cluster/commit/3220c2cd9749c2a25be6b05bf0e06c5b9666511d))
- *(molecule)* Check a PKI rotation while both roots are live ([c028668](https://github.com/DragonBishop/data_science_cluster/commit/c028668337aeae74a8d24f616f54da4717d7312b))
- *(opentofu)* Run tofu test from tests/opentofu ([5302fb0](https://github.com/DragonBishop/data_science_cluster/commit/5302fb0a5ed69f48f89872810c8687162df6cdbc))
- *(pytest)* Move the pytest suite to tests/pytest ([807b15b](https://github.com/DragonBishop/data_science_cluster/commit/807b15bac207f4f5f8d647cdc89d501b003aaf20))
- *(bats)* Move the Bats suite to tests/bats and cover uninstall ([d0222a5](https://github.com/DragonBishop/data_science_cluster/commit/d0222a5ed3c7271c01fe254f841f95020e2d8240))
- *(tetragon)* Verify runtime alerts and isolate the core-test canary from status ([a455499](https://github.com/DragonBishop/data_science_cluster/commit/a4554999b510088addc43d31d404030d5e7c1111))

### ⚙️ Miscellaneous Tasks

- *(changelog)* List package updates under Dependencies ([29e3062](https://github.com/DragonBishop/data_science_cluster/commit/29e3062fc4103b82fc047afa3c3fdda87a6e2922))
- *(devcontainer)* Update editor extensions ([770822a](https://github.com/DragonBishop/data_science_cluster/commit/770822a17beeb5bb23bbcba4c90e9472034fbb47))
- Keep ignore rules in the root .gitignore ([ba243d4](https://github.com/DragonBishop/data_science_cluster/commit/ba243d4f0b0190e3047d8e681288fbf287b1256a))
- Run each OS's e2e in its own workflow after the unit tests pass ([5d31bab](https://github.com/DragonBishop/data_science_cluster/commit/5d31bab62b1165985c78bbe98917e7f10fa48a8a))
- Verify unit and bootstrap results against pull request scope ([225b8f5](https://github.com/DragonBishop/data_science_cluster/commit/225b8f5a692dcfe0f38cb8e51df68311602e2230))

## [3.5.0](https://github.com/DragonBishop/data_science_cluster/compare/v3.4.0...v3.5.0) - 2026-12-07

### 🚀 Features

- *(tekton)* Run pipelines through Kubernetes API ([4e94d96](https://github.com/DragonBishop/data_science_cluster/commit/4e94d96d4896dae57467691df57a5f6dd0a3179d))
- *(database)* Create verified dump archives ([b636d53](https://github.com/DragonBishop/data_science_cluster/commit/b636d53ba78832fb8c6d68c19572ddef5c767b3f))
- *(just)* Standardize cluster command interface ([cf5a34b](https://github.com/DragonBishop/data_science_cluster/commit/cf5a34b81bc023b3305420e6c4555abe8527f7d8))
- *(devcontainer)* Add Just editor and build tools ([7d3d317](https://github.com/DragonBishop/data_science_cluster/commit/7d3d31760689343d2c3c8006ec31c620dfd7801e))

### 🐛 Bug Fixes

- *(k3s)* Preserve workstation kubeconfig metadata ([bad60d8](https://github.com/DragonBishop/data_science_cluster/commit/bad60d805f01c1d3d3a12ba399647094b5159fcd))
- *(shellcheck)* Avoid grep pipelines under pipefail ([c58e68d](https://github.com/DragonBishop/data_science_cluster/commit/c58e68da3a975e81f5837aab8a82a78f7fe46b4e))

### 📚 Documentation

- *(api)* Center cluster guides on API reference ([d036d8b](https://github.com/DragonBishop/data_science_cluster/commit/d036d8bff6e4a719d6be16d07e596b474a0117b1))

### 🧪 Testing

- *(ansible)* Add cluster playbook syntax check ([208d8af](https://github.com/DragonBishop/data_science_cluster/commit/208d8afbd132abc91212575ee679874237a25b95))

### 📦 Dependencies

- *(deps)* Lock file maintenance ([29c9815](https://github.com/DragonBishop/data_science_cluster/commit/29c9815a335eed14b11aadb4cb02d61d1292e1bd))
  - `ansible-compat` 26.11.0 → 26.11.1
  - `ansible-lint` 26.11.0 → 26.11.1
  - `charset-normalizer` 3.5.2 → 3.5.3
  - `coverage` 7.17.4 → 7.17.5
  - `durationpy` 0.11 → 0.12
  - `filelock` 4.3.0 → 4.3.2
  - `ipython` 9.18.1 → 9.19.1
  - `molecule` 26.11.0 → 26.11.1
  - `packaging` 26.3 → 26.4
  - `platformdirs` 4.14.8 → 4.14.9
  - `prek` 0.5.11 → 0.5.12
- *(deps)* Update devcontainers ([ce4db4a](https://github.com/DragonBishop/data_science_cluster/commit/ce4db4a24e89733b7655fe1ea53bd932fe73c897))
  - `cli/cli` v2.106.0 → v2.106.1
  - `astral-sh/uv` 0.13.10 → 0.13.13
  - `opentofu/opentofu` v1.13.10 → v1.13.11
  - `tektoncd/cli` v0.47.0 → v0.47.1
- *(deps)* Update pre-commit hook rvben/rumdl-pre-commit to v0.3.11 ([694442b](https://github.com/DragonBishop/data_science_cluster/commit/694442bf3d63e1d2416f601908b3e7166922489b))
  - `rvben/rumdl-pre-commit` v0.3.10 → v0.3.11
- *(deps)* Update ci and images ([de3eae4](https://github.com/DragonBishop/data_science_cluster/commit/de3eae482fdd3741a9022080747fffb32b825781))
  - `zot` 0.1.136 → 0.1.137
  - `tektoncd/operator` v0.82.0 → v0.82.1
  - `aquasec/trivy` 0.76.2 → 0.77.0
- *(deps)* Update helm release kube-prometheus-stack to v94.5.0 ([8c74642](https://github.com/DragonBishop/data_science_cluster/commit/8c74642dcd4063a72afadb572f554d6d855f13c0))
  - `kube-prometheus-stack` 94.2.2 → 94.5.0
- *(deps)* Update dependency k3s-io/k3s to v1.37.3+k3s1 ([0626bdb](https://github.com/DragonBishop/data_science_cluster/commit/0626bdbc7c9c0e132332b2ae539662f224de208b))
  - `k3s-io/k3s` v1.37.2+k3s1 → v1.37.3+k3s1
- *(deps)* Update github actions ([add7f08](https://github.com/DragonBishop/data_science_cluster/commit/add7f081b84a6a825ef18c137769c88c8114f0ba))
  - `astral-sh/setup-uv` v10.4.0@1db35dd → v10.4.2@36300ba
  - `tektoncd/cli` v0.47.0 → v0.47.1
  - `renovate/renovate` 45.6.4 → 45.16.1
  - `koalaman/shellcheck-alpine` v0.11.0 → v0.12.0
  - `semgrep/semgrep` 1.187.0 → 1.188.0
- *(deps)* Update helm release seaweedfs to v4.56.0 ([1c15b29](https://github.com/DragonBishop/data_science_cluster/commit/1c15b29c7d8dde9e4a1c6e696c5f81c7aad401e1))
  - `seaweedfs` 4.55.0 → 4.56.0

## [3.4.0](https://github.com/DragonBishop/data_science_cluster/compare/v3.3.0...v3.4.0) - 2026-12-07

### 🚀 Features

- *(bash)* Use promtool to read status metrics split between node and cluster resources ([38475d3](https://github.com/DragonBishop/data_science_cluster/commit/38475d3f8052e1bedd7e2b5417a49b80b26d234d))
- *(k3s)* Keep names clients store in the workstation kubeconfig ([ddb59a1](https://github.com/DragonBishop/data_science_cluster/commit/ddb59a18663699d1fa4fe582835015991c7b5707))
- *(databases)* Declare the owner roles as CNPG DatabaseRoles ([d8250e0](https://github.com/DragonBishop/data_science_cluster/commit/d8250e0bd63352a59dd6a8f933797b2b0651e1a8))
- *(databases)* Run PostgreSQL on the CNPG minimal image with extension images ([67b6a29](https://github.com/DragonBishop/data_science_cluster/commit/67b6a29629f2a38ca98763e604274bcd1477429f))

### 🐛 Bug Fixes

- *(bash)* Wait for the CNPG operator before resuming scheduled backups ([e35f340](https://github.com/DragonBishop/data_science_cluster/commit/e35f34029abd27b1ec0bffd3d707dd5b9dad9e3f))
- *(openbao)* Warn that lost seal keys and tokens lock out OpenBao ([63e56d2](https://github.com/DragonBishop/data_science_cluster/commit/63e56d2731ea9c7ee5d3b145e0f9298cc3343915))
- *(databases)* Let Flux remove Cluster fields the bootstrap Job created ([bcd00ce](https://github.com/DragonBishop/data_science_cluster/commit/bcd00ce2a0ba094bae9a86c2ccb7ba6764fa471b))
- *(k3s)* Give PostgreSQL time to stop at a host shutdown ([5ae0af3](https://github.com/DragonBishop/data_science_cluster/commit/5ae0af3d5decfcb23c480fdeae72fe8aa63c7c21))

### 📚 Documentation

- Show dnf errors in the config-manager install step ([c9f1896](https://github.com/DragonBishop/data_science_cluster/commit/c9f18966f077d1963c535e29e057ba2822f85ca4))
- Describe the CNPG resources, per-OS e2e and workstation kubeconfig ([f869904](https://github.com/DragonBishop/data_science_cluster/commit/f86990422060d3855498941c0111d0aa45ac99f0))

### ♻️ Refactor

- *(bash)* Hibernate and resume postgres-cluster with kubectl cnpg ([b47fe4d](https://github.com/DragonBishop/data_science_cluster/commit/b47fe4df4e605b15aa7799ca1a1d27dfc94d6649))
- *(databases)* Split databases-backups.yaml by resource ([fa4d15e](https://github.com/DragonBishop/data_science_cluster/commit/fa4d15e009b4be258dc7a63d3cd75729add9defd))

### 🧪 Testing

- *(molecule)* Streamline PKI rotation checks ([d1e8506](https://github.com/DragonBishop/data_science_cluster/commit/d1e8506dfc90e34731be0cfc4cdb29fbda03b9ec))

### 📦 Dependencies

- *(deps)* Update cluster devcontainer ([b87abf2](https://github.com/DragonBishop/data_science_cluster/commit/b87abf21ea636b34ec314199ff8a6c9ee18b1783))
  - `astral-sh/uv` 0.13.0 → 0.13.10
  - `helm/helm` v4.3.0 → v4.3.2
  - `cilium/cilium-cli` v0.20.1 → v0.20.3
  - `tektoncd/cli` v0.46.1 → v0.47.0
- *(deps)* Update github actions ([45af9e8](https://github.com/DragonBishop/data_science_cluster/commit/45af9e84ff614d4f00eebce84b48e9d396278db3))
  - `opentofu/opentofu` v1.13.10 → v1.13.11
  - `renovate/renovate` 45.4.0 → 45.6.4

### ⚙️ Miscellaneous Tasks

- Trim comments across repository ([f4c3e00](https://github.com/DragonBishop/data_science_cluster/commit/f4c3e0052b097e624aed6594b2823d1898e0cf8c))
- Add cluster-tools, cluster-test and cluster-diagnostics actions ([279f7da](https://github.com/DragonBishop/data_science_cluster/commit/279f7da83131aba15df2e3cc63b0b085a1b1bebe))
- Add cluster-vm-start and cluster-vm-load actions ([4376e3d](https://github.com/DragonBishop/data_science_cluster/commit/4376e3d50af9b47dde684c28e8d0cb3106cd6e56))
- Replace e2e.yml with per-OS e2e workflows ([0eb3a42](https://github.com/DragonBishop/data_science_cluster/commit/0eb3a42167e882af707e1024d2bc0d7019425d3b))
- Run ZAP from a cluster-zap action ([ca54807](https://github.com/DragonBishop/data_science_cluster/commit/ca54807ce21a379b6c45ad2268f7c2d1a2c7ec4a))
- *(renovate)* Group updates by component area ([69e11c0](https://github.com/DragonBishop/data_science_cluster/commit/69e11c0e6e5ff7f6fc30e5f7c74a5c5490686ff9))

## [3.3.0](https://github.com/DragonBishop/data_science_cluster/compare/v3.2.0...v3.3.0) - 2026-12-07

### 🐛 Bug Fixes

- *(image-build)* Get image-build through fetch, plan and build ([a3fc13c](https://github.com/DragonBishop/data_science_cluster/commit/a3fc13c3bd6e6a0366598dba65172b54526a0b13))
- *(devcontainer)* Clear the image-build scan findings ([2730fc4](https://github.com/DragonBishop/data_science_cluster/commit/2730fc4d959ed6cb2b5b817a5c16c5c815b08b6e))

### 📚 Documentation

- Describe ansible-core, Python 3.15, the collection requirements and the image-build SVID name ([31bd834](https://github.com/DragonBishop/data_science_cluster/commit/31bd834f0ef6161e12612cdd77304b8e6d236886))

## [3.2.0](https://github.com/DragonBishop/data_science_cluster/compare/v3.1.0...v3.2.0) - 2026-12-07

### ♻️ Refactor

- *(ansible)* Run the bootstrap and rotation playbooks as role lists ([3039d01](https://github.com/DragonBishop/data_science_cluster/commit/3039d01e998e189900a5569353db1eb967b7ac08))

### ⚙️ Miscellaneous Tasks

- Test the OpenBao credentials handler and switch the devcontainers to ty ([e72e757](https://github.com/DragonBishop/data_science_cluster/commit/e72e7571debc6279afda4e79f9d3286f1d6969a3))

## [3.1.0](https://github.com/DragonBishop/data_science_cluster/compare/v3.0.0...v3.1.0) - 2026-12-07

### 🐛 Bug Fixes

- *(ansible)* Ask for the bootstrap secrets first and report only OpenBao's credentials ([f440175](https://github.com/DragonBishop/data_science_cluster/commit/f440175553f11fed963fc3cddb4b9e33f5acd032))
- *(workstation-trust)* Accept y/n answers and write the Postgres CA ([8acebb1](https://github.com/DragonBishop/data_science_cluster/commit/8acebb1ae98882d831e183336de01700f03ed666))

### 📚 Documentation

- Describe the up-front prompts, the trust answers and the Postgres CA file ([2c68276](https://github.com/DragonBishop/data_science_cluster/commit/2c682766c9d223f074fa68e741ba9d48012c1fe4))

### ♻️ Refactor

- *(ansible)* Remove the SPIRE rotation diagnostics ([56b8e1e](https://github.com/DragonBishop/data_science_cluster/commit/56b8e1e1eab95404ebd0a910dc0eebb496c7f7a3))

## [3.0.0](https://github.com/DragonBishop/data_science_cluster/compare/v2.9.0...v3.0.0) - 2026-12-01

### 🚀 Features

- *(k3s)* Pull images by Zot's own hostname ([497567e](https://github.com/DragonBishop/data_science_cluster/commit/497567e89271c9c3d7db77d3a8b1f64f05c37777))
- *(openbao)* Add cert auth for image-build and a desktop issuer role for observability ([4fcc4b3](https://github.com/DragonBishop/data_science_cluster/commit/4fcc4b321cce192ca071d9478f8e279e9b0ba50a))
- *(zot)* Let tekton-builder push to images/** and keep 10 tags ([c45f7ac](https://github.com/DragonBishop/data_science_cluster/commit/c45f7aca0f12f304a4401ed9417114ab9169a66f))
- *(tekton)* Configure identity and access for image builds ([3811a1a](https://github.com/DragonBishop/data_science_cluster/commit/3811a1afcb25230fd6fedebf460cd9b0aa3ae82a))
- *(tekton)* Fetch and verify Flux source artifacts ([322cb44](https://github.com/DragonBishop/data_science_cluster/commit/322cb441326c63e9c2b6bede6da5c43eeb81b60d))
- *(tekton)* Build, scan, and push images to Zot ([2faac1c](https://github.com/DragonBishop/data_science_cluster/commit/2faac1c121769d10a110b1ad430bf6bfb815d0b9))
- *(tekton)* Orchestrate image builds from GitRepository artifacts ([5b7ed9e](https://github.com/DragonBishop/data_science_cluster/commit/5b7ed9e5eed6457d9b16f0f2462c140b21ca5c16))
- *(tekton)* Start image-build on new GitRepository artifacts ([6fc115a](https://github.com/DragonBishop/data_science_cluster/commit/6fc115a1b6e2cb97b464bd3fc7970dc4d289063c))
- *(prometheus)* Serve Prometheus to the workstation on 127.0.0.1:12002 ([23dd689](https://github.com/DragonBishop/data_science_cluster/commit/23dd6891122ce6c884c4cffaf425ee188b4b5897))
- *(just)* Run status from status.sh and start core-test and image-build with tkn ([47860fc](https://github.com/DragonBishop/data_science_cluster/commit/47860fc637a75b81c50fe4a5a4c0dc2062fbc40a))
- *(workstation-trust)* Trust the CAs on CachyOS ([cd5dbde](https://github.com/DragonBishop/data_science_cluster/commit/cd5dbde7d395590452e5213b5de392d596a6eb4e))
- *(seaweedfs)* [**breaking**] Run SeaweedFS in the chart's all-in-one mode ([29fcfbd](https://github.com/DragonBishop/data_science_cluster/commit/29fcfbdedaf506693c5eb0a0cfc3fb0d3927de72))
- *(opentofu)* Own SeaweedFS's S3 admin key pair in OpenTofu ([7fa8d7c](https://github.com/DragonBishop/data_science_cluster/commit/7fa8d7c02a2b306f2c78ef62c359cbb15f6c0f7a))
- *(opentofu)* Prompt for the Grafana and SeaweedFS admin passwords ([48537a0](https://github.com/DragonBishop/data_science_cluster/commit/48537a04fdf8accf46130385e501094c0d7caaee))
- *(seaweedfs)* Serve the admin UI on localhost:12003 ([0569743](https://github.com/DragonBishop/data_science_cluster/commit/0569743bea5b2d04510d7d39c773b5564da59c71))
- *(uninstall)* Delete the old OpenBao's S3 users from kept SeaweedFS storage ([a644356](https://github.com/DragonBishop/data_science_cluster/commit/a644356e07f9e50eeaa73021e81daf1285f66487))
- *(devcontainer)* Install the devcontainers' CLIs from cluster-config pins ([b9a5686](https://github.com/DragonBishop/data_science_cluster/commit/b9a5686182e18d832d50d4fb854d857da04fa596))
- *(image-build)* Build the cluster devcontainer into Zot ([f88ff3e](https://github.com/DragonBishop/data_science_cluster/commit/f88ff3eb7c3c4b78a65c94fc8706014c9f13c5e5))
- *(devcontainer)* Add the devcontainer namespace's egress policy and RBAC ([a50e34d](https://github.com/DragonBishop/data_science_cluster/commit/a50e34de6ea025add14be5132967accc083f8575))
- *(k3s)* Remove images unused for KUBELET_IMAGE_MAXIMUM_GC_AGE ([802b802](https://github.com/DragonBishop/data_science_cluster/commit/802b8026388aa5ae35bffe05594dc4de59450898))
- *(devcontainer)* Start the in-cluster devcontainer on demand with a persistent workspace ([fc8d973](https://github.com/DragonBishop/data_science_cluster/commit/fc8d973bb3a130ae698e42d0c25f8a049df67368))
- *(opentofu)* [**breaking**] Issue the PKI from generations of roots ([635b9e0](https://github.com/DragonBishop/data_science_cluster/commit/635b9e09dc85724e1d47a6ccd78aa2770d82137c))
- *(ansible)* Move the cluster onto new PKI generations with just trust-rotate ([d355c05](https://github.com/DragonBishop/data_science_cluster/commit/d355c058a94ff7066ed5900a5ebdf1e5f092b39c))

### 🐛 Bug Fixes

- *(observability)* Send alerts over HTTPS and scrape the API server and kubelet by token ([ac73765](https://github.com/DragonBishop/data_science_cluster/commit/ac737655845bc141ea5c62ac5ba577285573803f))
- *(ansible)* Read OpenBao's status through kubectl exec and guard the admin login steps ([e004325](https://github.com/DragonBishop/data_science_cluster/commit/e004325e2035bd6adf7d1539bbb0047ed03c32b7))
- *(ansible)* Preserve trust generation order ([d856155](https://github.com/DragonBishop/data_science_cluster/commit/d856155756c58ba5acd9f7f64ef2014267a808d7))

### 📚 Documentation

- Describe image-build, the Prometheus UI and status.sh ([5284cbf](https://github.com/DragonBishop/data_science_cluster/commit/5284cbff6cd4948356017f7f5d4001538830e53c))
- Describe the tekton-ci namespace, the openbao and tetragon-policies Kustomizations and the bats tests ([7256d96](https://github.com/DragonBishop/data_science_cluster/commit/7256d96b4f218084f171837d773a978cc588b16f))
- Describe SeaweedFS all-in-one and devcontainer publishing ([aabe90c](https://github.com/DragonBishop/data_science_cluster/commit/aabe90c76476c8b8598ecd650c574a93aa4dbdd7))
- Describe PKI rotation through generations ([7e8030f](https://github.com/DragonBishop/data_science_cluster/commit/7e8030f7b07343a249a339b2547016eca7d4aef6))

### ♻️ Refactor

- *(core-test)* Check Zot with one request per step ([a703205](https://github.com/DragonBishop/data_science_cluster/commit/a70320556e972d15b0cdd957a90f5bf773ed7e36))
- *(flux)* Merge the patches the four controllers share ([46fe01c](https://github.com/DragonBishop/data_science_cluster/commit/46fe01cb1b552e22d21f1b7b5dc9c74cc372c1cf))
- *(openbao)* Deploy server/ and security/ from one openbao Kustomization ([060d16c](https://github.com/DragonBishop/data_science_cluster/commit/060d16ceabb02ddcc8fb7701ec5c2b50c669add7))
- *(tekton)* Run workloads in tekton-ci and the controllers and Dashboard in tekton-pipelines ([eb47381](https://github.com/DragonBishop/data_science_cluster/commit/eb4738166cedb9a4d9edab3c294fbb87f1e33e16))
- *(tetragon)* Apply the TracingPolicy and its alert rule from tetragon-policies ([2fade76](https://github.com/DragonBishop/data_science_cluster/commit/2fade761e3615da174c5bff333de0cd9636139b0))
- *(openbao)* [**breaking**] Remove the Raft snapshot chain ([4a271d3](https://github.com/DragonBishop/data_science_cluster/commit/4a271d3c1302a1802915baa38f37d62164d833e1))

### 🧪 Testing

- *(bash)* Run the cluster scripts against fake commands with bats ([4a71d78](https://github.com/DragonBishop/data_science_cluster/commit/4a71d78f097d0a5960b0192c489ef50db7cecf01))
- *(e2e)* Pass the typed admin passwords and run ZAP only on dispatch ([458ca8e](https://github.com/DragonBishop/data_science_cluster/commit/458ca8e419c2e2caa1cf53b1c7d70e28ca27fb78))
- *(molecule)* Rotate the PKI in the full-playbook scenario ([e66e4d8](https://github.com/DragonBishop/data_science_cluster/commit/e66e4d847ac640f19e16085773cfbc94c15f0c89))

### 📦 Dependencies

- *(deps)* Require pgiscluster 0.5.1 ([133f881](https://github.com/DragonBishop/data_science_cluster/commit/133f88194cde18ad2102c02a60ec98b6efe11206))
  - `pgiscluster` >=0.2.0 → >=0.5.1
  - `pgiscluster` 0.4.0 → 0.5.1

### ⚙️ Miscellaneous Tasks

- *(devcontainer)* Publish the cluster devcontainer to GHCR ([d8b0783](https://github.com/DragonBishop/data_science_cluster/commit/d8b0783ca3d23e3ea55b78b15cc799be4c24d5fe))
- *(release)* Relabel prior releases as 2.7.0 through 2.9.0 ([50a1676](https://github.com/DragonBishop/data_science_cluster/commit/50a16763f379c271c396fa5255ffdb9251477d84))

## [2.9.0](https://github.com/DragonBishop/data_science_cluster/compare/v2.8.0...v2.9.0) - 2026-11-30

### 🚀 Features

- *(observability)* Allow Grafana plugin downloads and enable Loki patterns ([6993365](https://github.com/DragonBishop/data_science_cluster/commit/69933655611b692f8a3802e30ffe71df9078f829))
- *(zot)* Serve Zot's web UI and open it with just ui zot ([df93665](https://github.com/DragonBishop/data_science_cluster/commit/df93665b285af902470f02b5a4ab785eb72828e8))
- *(firewall)* Configure ufw on Arch ([5ec6aad](https://github.com/DragonBishop/data_science_cluster/commit/5ec6aad50f00e6ab0050eda7917812ce51704d72))
- *(workstation-trust)* Trust the CAs on Arch ([6e3fe1d](https://github.com/DragonBishop/data_science_cluster/commit/6e3fe1da44bf12d7960e67372eba6f0167929530))
- *(postgres)* Add PgBouncer transaction pooling ([7899377](https://github.com/DragonBishop/data_science_cluster/commit/7899377b6de3109f25a5def4058e6ddd3e78a077))

### 🐛 Bug Fixes

- *(k3s)* Stop pods gracefully at shutdown and collect terminated pods ([98e6160](https://github.com/DragonBishop/data_science_cluster/commit/98e61600b9e8d6d2d4d59c966c24f8a2d8f49f61))
- *(bash)* Drain the node on stop and uncordon it on start ([05d7dc0](https://github.com/DragonBishop/data_science_cluster/commit/05d7dc0532c5aba9ac078e6d07efb6203ade95e3))
- *(ansible)* Run core-test only when Flux is provisioned ([51e0451](https://github.com/DragonBishop/data_science_cluster/commit/51e0451141b60a85f08a180679c54414f83b1c06))
- Queue Cilium endpoint creation and mark the SeaweedFS master ready sooner ([e0e7703](https://github.com/DragonBishop/data_science_cluster/commit/e0e77032c7c0b636389a7ed2a2e122e54ea9dc69))
- *(observability)* Verify the kubelet's certificate and drop duplicate k3s series ([c5c020d](https://github.com/DragonBishop/data_science_cluster/commit/c5c020db15c639c1ea5df1b8d8abb0fa518e367b))
- Size requests from observed use and turn off Pipelines-as-Code ([950abf9](https://github.com/DragonBishop/data_science_cluster/commit/950abf92db99d33b9aa4d036b1d4e2cf7ec2ec87))
- Tighten Grafana and Zot browser security from the ZAP report ([68311b7](https://github.com/DragonBishop/data_science_cluster/commit/68311b747461f4512bec8e2f584807c523256991))
- *(metrics)* Restrict PostgreSQL monitoring to instance pods ([6ce3dfb](https://github.com/DragonBishop/data_science_cluster/commit/6ce3dfb9ce8e7a12cf6c23c6e1bc25e7eae2b3d0))

### 📚 Documentation

- Describe node drain, core-test tagging, Grafana egress and Loki patterns ([1e6b430](https://github.com/DragonBishop/data_science_cluster/commit/1e6b4309bab3f4a38f674cf41873e99573756f30))
- Describe the kubelet monitor, Flux memory patch and Pipelines-as-Code setting ([9d2dda6](https://github.com/DragonBishop/data_science_cluster/commit/9d2dda6e217abf8cad8fafe9358e793faa72ba26))
- Describe the Arch e2e job and ufw on Arch ([91d91fa](https://github.com/DragonBishop/data_science_cluster/commit/91d91fa82915edd534dd3059c663b8d98668c6aa))
- List ZAP in the README ([0f50bae](https://github.com/DragonBishop/data_science_cluster/commit/0f50bae180d313bf88b0af94737e18aeb40c1116))

### ♻️ Refactor

- Merge repeated rules and blocks and drop chart defaults ([a80712a](https://github.com/DragonBishop/data_science_cluster/commit/a80712a21234c8f0596d763af413a8fa7ba118f9))
- *(triggers)* Remove tekton-triggers-admission.yaml and replace with el-flux-events-otel secret. ([cc24d84](https://github.com/DragonBishop/data_science_cluster/commit/cc24d8470b9b97c869875a60e9f41688fdc0bebc))
- *(ansible)* Print the Grafana login only when it exists ([1d3e24f](https://github.com/DragonBishop/data_science_cluster/commit/1d3e24fc5d463ef9d6c01462653fd13877e12fa0))

### 📦 Dependencies

- *(deps)* Lock file maintenance ([dac83bc](https://github.com/DragonBishop/data_science_cluster/commit/dac83bc6c3243c911f728ed1e9e11d237456dcda))
  - `numpy` 2.5.4 → 2.5.5
- *(deps)* Update github actions ([53c254f](https://github.com/DragonBishop/data_science_cluster/commit/53c254ffcb1c8d1b7a808e68abc41b8ae49ad535))
  - `semgrep/semgrep` 1.185.0 → 1.186.0
  - `MishaKav/pytest-coverage-comment` v1.13.0@9516bf7 → v1.13.1@4cfb48e
- *(deps)* Update helm release kube-prometheus-stack to v93.9.0 ([e00f610](https://github.com/DragonBishop/data_science_cluster/commit/e00f6105730b7a506b365c807965c55a5a3e8e30))
  - `kube-prometheus-stack` 93.6.1 → 93.9.0
- *(deps)* Lock file maintenance ([bd2f36c](https://github.com/DragonBishop/data_science_cluster/commit/bd2f36cea84fc27ec00b430dd26aa8c99da93df2))
  - `ansible` 14.6.0 → 15.0.0
  - `ansible-core` 2.21.6 → 2.22.0
  - `bracex` 3.2.3 → 3.2.4
  - `certifi` 2026.10.23 → 2026.11.20
  - `coverage` 7.17.3 → 7.17.4
  - `filelock` 4.2.10 → 4.3.0
  - `jsonpatch` 1.47 → 1.48
  - `kubernetes` 37.0.2 → 37.0.3
  - `platformdirs` 4.14.5 → 4.14.8
  - `prek` 0.5.10 → 0.5.11
  - `pydantic` 2.14.3 → 2.14.4
  - `pydantic-core` 2.50.4 → 2.50.5
  - `pyyaml` 6.0.3 → 6.0.4
  - `ruff` 0.17.5 → 0.17.6
  - `sqlalchemy` 2.1.8 → 2.1.9
  - `wcmatch` 12.0.3 → 12.0.4
  - `wcwidth` 0.9.4 → 0.9.5
- *(deps)* Update python-copier-template-ds to v2.4.1 ([d321ebe](https://github.com/DragonBishop/data_science_cluster/commit/d321ebed200d367b85d626dd4e7dcef2f365ebd9))
  - `python-copier-template-ds` v2.3.1 → v2.4.1
  - `prek` >=0.5.10 → >=0.5.11
- *(deps)* Update github actions ([ff14a8b](https://github.com/DragonBishop/data_science_cluster/commit/ff14a8bd31ea802047092e74e065e3c075d524df))
  - `astral-sh/setup-uv` v10.3.3@68559e9 → v10.4.0@1db35dd
  - `zizmorcore/zizmor-action` v0.8.1@45d7276 → v0.9.1@a818f16
  - `renovate/renovate` 44.251.0 → 44.257.9
  - `actions/create-github-app-token` v3.3.0@64ab729 → v3.4.0@f418cff
- *(deps)* Update dependency kubernetes/kubernetes to v1.37.3 ([a081eb2](https://github.com/DragonBishop/data_science_cluster/commit/a081eb2adf268a730d016fb72ec275e7b038cbca))
  - `kubernetes/kubernetes` v1.37.2 → v1.37.3
- *(deps)* Update pre-commit hook rvben/rumdl-pre-commit to v0.3.10 ([f888b67](https://github.com/DragonBishop/data_science_cluster/commit/f888b671306dd828962ec46ed6be36cf035b81fe))
  - `rvben/rumdl-pre-commit` v0.3.5 → v0.3.10
- *(deps)* Update cluster components ([a69d861](https://github.com/DragonBishop/data_science_cluster/commit/a69d8617e1375380338c2a90aa3e169a2c14b04f))
  - `seaweedfs` 4.54.0 → 4.55.0
  - `zot` 0.1.135 → 0.1.136
  - `ghcr.io/spiffe/spiffe-helper` 0.12.3 → 0.12.4
  - `kube-prometheus-stack` 93.9.0 → 94.2.2
  - `alpine/k8s` 1.37.2 → 1.37.3
  - `spire` 0.31.0 → 0.31.1
- *(deps)* Update github actions ([cf09ce9](https://github.com/DragonBishop/data_science_cluster/commit/cf09ce911ba867e912119abd27781b517f13e19b))
  - `opentofu/opentofu` v1.13.9 → v1.13.10
  - `zizmorcore/zizmor-action` v0.9.1@a818f16 → v0.9.2@1b4550e
  - `renovate/renovate` 44.257.9 → 45.4.0
  - `semgrep/semgrep` 1.186.0 → 1.187.0
  - `zizmorcore/zizmor` 1.32.0 → 1.33.1

### ⚙️ Miscellaneous Tasks

- *(e2e)* Bootstrap in an Arch Lima VM ([f328f0e](https://github.com/DragonBishop/data_science_cluster/commit/f328f0ef85cd073be5fd12bad5543135f4f9455d))
- *(e2e)* Scan the cluster's web UIs with ZAP ([a7c4b98](https://github.com/DragonBishop/data_science_cluster/commit/a7c4b98b340d0150ca0153bcccc7f2111e8cc53c))
- *(e2e)* Give ZAP's passive scan more time than its active scans ([6aaa329](https://github.com/DragonBishop/data_science_cluster/commit/6aaa329d4eaa9f205019b76555acac84b15f5733))

## [2.8.0](https://github.com/DragonBishop/data_science_cluster/compare/v2.7.0...v2.8.0) - 2026-11-22

### 🚀 Features

- *(ansible)* Add the workstation_trust playbook ([7091955](https://github.com/DragonBishop/data_science_cluster/commit/7091955c5d59c4855850c1ad31f87a387fd141b8))

### 🐛 Bug Fixes

- *(ansible)* Print credentials at the end of every run ([d1e54a8](https://github.com/DragonBishop/data_science_cluster/commit/d1e54a8b7db1c619e5a6896b2af9bbf14b672f65))
- *(k3s)* Raise the host's inotify limits ([a372a43](https://github.com/DragonBishop/data_science_cluster/commit/a372a43e5629ec8b153e38129d68cc4845bd5ea1))

### 📚 Documentation

- Describe the workstation_trust playbook, inotify limits and just ui grafana ([ca35e65](https://github.com/DragonBishop/data_science_cluster/commit/ca35e65996faf1386c63c2065fedae2a1298e6f4))

### 📦 Dependencies

- *(deps)* Sync uv.lock with pyproject.toml ([4ca3fd2](https://github.com/DragonBishop/data_science_cluster/commit/4ca3fd2c47e38817efefc36f2c3c51bc69d80f63))
  - `coverage` - → 7.17.3
  - `pytest-cov` - → 7.1.0

## [2.7.0](https://github.com/DragonBishop/data_science_cluster/compare/v2.6.0...v2.7.0) - 2026-11-22

### 🚀 Features

- *(tekton)* Add the fetch-source and flux-ready Tasks ([487d6ee](https://github.com/DragonBishop/data_science_cluster/commit/487d6ee8a9f52657d09e6a02ca33134db636ae68))
- *(tekton)* Add the OpenBao and PostgreSQL SVID login Tasks ([3b9815a](https://github.com/DragonBishop/data_science_cluster/commit/3b9815a7088c305bc17377455453c5cd7536c3cb))
- *(tekton)* Run the new Tasks in core-test ([2507147](https://github.com/DragonBishop/data_science_cluster/commit/2507147904e67ec375303910b851336ecfa2dedb))
- *(tekton)* Add the postgres-database-applied and workloads-ready Tasks ([1c4eb39](https://github.com/DragonBishop/data_science_cluster/commit/1c4eb39a48f01584cb12910288c2b9d7f6f0933a))
- *(tekton)* Check that OpenBao and PostgreSQL refuse logins without a client certificate ([2736abc](https://github.com/DragonBishop/data_science_cluster/commit/2736abc51e93e8d811cd1e36c4d020e74516ef21))
- *(tekton)* Check client-certificate refusals and network-policy denials in core-test ([23e3035](https://github.com/DragonBishop/data_science_cluster/commit/23e30353c5b06384cca8169285e6a7bcccc481cf))
- *(tekton)* Log in as the data-science client, add code-quality, guard run ServiceAccounts ([cd72161](https://github.com/DragonBishop/data_science_cluster/commit/cd7216126a3cf8af020fe21cb1e212ace9a1abf2))
- *(tekton)* Run core-test and code-quality while Flux follows a pull request ([f0818b2](https://github.com/DragonBishop/data_science_cluster/commit/f0818b2e664f9b743878e528067c5a1027082902))
- *(ansible)* End every playbook run with core-test ([7ab45a8](https://github.com/DragonBishop/data_science_cluster/commit/7ab45a8284cbea159d481ae5e9dc26da0f81e75a))
- *(pki)* Add a constrained desktop CA and namespaced issuers ([7014134](https://github.com/DragonBishop/data_science_cluster/commit/701413456565887a22abb1ad5b2af9e9207e374a))
- *(gateway)* Issue edge certificates from the desktop CA ([1342e03](https://github.com/DragonBishop/data_science_cluster/commit/1342e03f446ba7e34cc2bf466ebe3359b7c23759))
- *(bootstrap)* Prompt to trust the desktop and OpenBao CAs ([4cdb5a0](https://github.com/DragonBishop/data_science_cluster/commit/4cdb5a08d8052e70dc246f7b2cc85ea05441c270))
- *(hubble)* [**breaking**] Serve the UI over HTTPS on localhost:12000 ([a04db4d](https://github.com/DragonBishop/data_science_cluster/commit/a04db4def35c559393e9ca5880c17aaf6a4f783b))
- *(tekton)* Serve the Dashboard over HTTPS on localhost:12001 ([2347796](https://github.com/DragonBishop/data_science_cluster/commit/2347796d824f9b69eb2ca3743424b721f86e6f22))
- *(just)* Add ui and core-test recipes ([0c46b28](https://github.com/DragonBishop/data_science_cluster/commit/0c46b28920159caf59edab04bb048df602f66579))
- *(metrics)* Add Prometheus, Alertmanager, and Grafana ([9705474](https://github.com/DragonBishop/data_science_cluster/commit/9705474f5a342c704bb162da76bbf81057188722))
- *(metrics)* Serve Cilium and Hubble metrics over TLS ([d2fc77d](https://github.com/DragonBishop/data_science_cluster/commit/d2fc77d5e680c8b82d32598b7f51987187c4ca9f))
- *(metrics)* Serve OpenBao metrics on a dedicated TLS listener ([d0e0b82](https://github.com/DragonBishop/data_science_cluster/commit/d0e0b82148e8fdb8d0ead98866103a195e2d58ca))
- *(metrics)* Serve SPIRE metrics over TLS ([7040ec1](https://github.com/DragonBishop/data_science_cluster/commit/7040ec141c4b84a63612befb42f659010a486515))
- *(metrics)* Serve PostgreSQL and CloudNativePG metrics over TLS ([4f78ffa](https://github.com/DragonBishop/data_science_cluster/commit/4f78ffa95f5c8b524aad44cc132854285536f12d))
- *(metrics)* Secure Flux, trust-manager, SeaweedFS, and CSI metrics ([dec6eaf](https://github.com/DragonBishop/data_science_cluster/commit/dec6eafe2515ba77208ff329c6bcb84bdfb984d2))
- *(metrics)* Serve cert-manager metrics over TLS ([9171a04](https://github.com/DragonBishop/data_science_cluster/commit/9171a040f1fee3bebf15ba1d398d04609fad1d6f))
- *(metrics)* Export Tekton telemetry to Prometheus over TLS ([3b5e4d3](https://github.com/DragonBishop/data_science_cluster/commit/3b5e4d37ee255e36a4f807eac9bdeb3fa32edf6d))
- *(metrics)* Alert on stale backups and credential rotation failures ([deda276](https://github.com/DragonBishop/data_science_cluster/commit/deda27622fc91fe1033b7d268c6962d8e69cfa17))
- *(ops)* Show firing alerts and failed scrapes in just status ([6296571](https://github.com/DragonBishop/data_science_cluster/commit/6296571822b0e7bf86af8a7a46814360ae6db0da))
- *(storage)* Provision Loki’s SeaweedFS bucket and credentials ([566e7b2](https://github.com/DragonBishop/data_science_cluster/commit/566e7b2cbbcec12a15cd8ce05f915b2ac829154c))
- *(observability)* Deploy Loki ([616a390](https://github.com/DragonBishop/data_science_cluster/commit/616a3909a86b7a0258a226a667fbcd5f174cbbd2))
- *(observability)* Collect Kubernetes logs with Alloy ([eadcf92](https://github.com/DragonBishop/data_science_cluster/commit/eadcf9214ad7e79c18fa366eac8bfcad6fbc6886))
- *(observability)* Add Loki as a Grafana datasource ([2631a77](https://github.com/DragonBishop/data_science_cluster/commit/2631a7763f548dae470856f974e6f364928b7f11))
- *(observability)* Add Tetragon runtime monitoring ([13a7759](https://github.com/DragonBishop/data_science_cluster/commit/13a775984cc5605dc233d2420dae5885cb92dcf8))
- *(uninstall)* Allow selective removal of persistent data ([6538b4d](https://github.com/DragonBishop/data_science_cluster/commit/6538b4da1002e6287cede37f6ec22d1dc721824d))
- *(ops)* Add OpenBao shell login and simplify cluster recipes ([bb5f824](https://github.com/DragonBishop/data_science_cluster/commit/bb5f824d9677dab0bbba0bbcb7fde3b9a03800ec))
- *(openbao)* Provision Zot S3 access and push credentials ([4728f76](https://github.com/DragonBishop/data_science_cluster/commit/4728f76b28b0689e0708b3b700f105158bc276bd))
- *(zot)* Add cluster-config vars and zot namespace ([d7eebac](https://github.com/DragonBishop/data_science_cluster/commit/d7eebaccbdccc404490a92dfd653372ae06e0fc3))
- *(zot)* Add Zot ServiceAccount, CSI credentials, network policy and storage prereqs ([541f687](https://github.com/DragonBishop/data_science_cluster/commit/541f687b02cd9914daa7406fbca4d752c8923ad2))
- *(zot)* Add HelmRelease, TLS certificate and Gateway route ([fbbe7be](https://github.com/DragonBishop/data_science_cluster/commit/fbbe7be43e8d7f2bd877bf696264ad7736be2b4e))
- *(zot)* Add Flux Kustomization and uninstall cleanup ([2bbe662](https://github.com/DragonBishop/data_science_cluster/commit/2bbe662914f158074aaff203a992641b7b3cdfc7))
- *(k3s)* Configure Zot as the cluster mirror registry ([f81c85e](https://github.com/DragonBishop/data_science_cluster/commit/f81c85ed4eb9fe3af51638c97fa3877ef3d354ba))

### 🐛 Bug Fixes

- *(tekton)* Make the spire, login and fetch-source Tasks fail correctly ([3173168](https://github.com/DragonBishop/data_science_cluster/commit/3173168bf32b89ba441c827a63541c4bb62d50f5))
- Raise the SPIRE agent memory limit and Hubble flow buffer, and admit instance status checks ([dd902d9](https://github.com/DragonBishop/data_science_cluster/commit/dd902d9b16bb3bbdcc674f4c52e07de37fe434d4))
- *(flux)* Correct drift in every HelmRelease ([34e89d9](https://github.com/DragonBishop/data_science_cluster/commit/34e89d9d1b1dae844adb7337550457868bd0a79f))
- *(databases)* Reject PostgreSQL connections without TLS ([bdfbc40](https://github.com/DragonBishop/data_science_cluster/commit/bdfbc404c6e35991685e8d2ba0558df32b90e57f))
- Harden bootstrap workloads and complete TektonConfig ([95644b7](https://github.com/DragonBishop/data_science_cluster/commit/95644b73fd166f97340706593af0043ec1629260))
- *(start-cluster)* Point a missing Cilium at just bootstrap --tags cilium ([96435ad](https://github.com/DragonBishop/data_science_cluster/commit/96435ad502c37452d55bf64d5986ecc5677dcd3d))
- *(preflight)* Match INSTALLATION.md and check the Flux CLI against gotk-components ([28cc2d4](https://github.com/DragonBishop/data_science_cluster/commit/28cc2d40abb5af6da17e256b557ccab1efaeb993))
- *(openbao)* Constrain the local CA to OpenBao server names ([d63b644](https://github.com/DragonBishop/data_science_cluster/commit/d63b64463b218e160a12dd0b9c78867373aa27f5))
- *(pki)* Allow Hubble UI client certificates ([59b8952](https://github.com/DragonBishop/data_science_cluster/commit/59b8952af5b004bff125bd98ebff3e9cdcffa51c))
- *(ci)* Run Tekton integration tests after cluster bootstrap ([b3b2673](https://github.com/DragonBishop/data_science_cluster/commit/b3b267343018e5a06200ffb415594613ffca94a1))

### 📚 Documentation

- *(openbao)* Remove the retired GPG recovery-key backup ([97cafe9](https://github.com/DragonBishop/data_science_cluster/commit/97cafe9bfdc94a63570aa0969b355466df2399bf))
- Describe core-test's checks, Pipeline access and PostgreSQL's TLS requirement ([ceab46e](https://github.com/DragonBishop/data_science_cluster/commit/ceab46ecf5cc45c2c73bb321926da91a7919b056))
- Describe pull-request runs, code-quality, client-login and the Ansible core-test step ([d7ab3bb](https://github.com/DragonBishop/data_science_cluster/commit/d7ab3bb0488cc87c57c7407cbed688d238ff7907))
- *(readme)* Rewrite architecture overview for current stack ([6b5a6c7](https://github.com/DragonBishop/data_science_cluster/commit/6b5a6c78aed7f84149dcd1d75df47ac4049ef4b6))
- *(installation)* Update for Zot, Alloy, Tetragon and desktop trust prompt ([fd4b0b8](https://github.com/DragonBishop/data_science_cluster/commit/fd4b0b83b3bc58e3c4db886ee18964b4c5dec07a))
- Update operations, troubleshooting, verification and network policy ([564c728](https://github.com/DragonBishop/data_science_cluster/commit/564c7287f5a3ed8194225479e9a11e702fa77dc5))
- *(accesspolicy)* Conciseness pass and backups accuracy fix ([f991e82](https://github.com/DragonBishop/data_science_cluster/commit/f991e82aee59ed64f8427593ed7d37bfb07a11ba))
- *(repository-structure)* Add subsections and trim file descriptions ([a506041](https://github.com/DragonBishop/data_science_cluster/commit/a50604149a4175a4a4497e13384d56de919348c6))

### ♻️ Refactor

- *(tekton)* Read cluster state through the view ClusterRole ([ddcd4f2](https://github.com/DragonBishop/data_science_cluster/commit/ddcd4f2fc757a8b38041d947cc3c16e7236a732d))
- Remove core-test's SPIFFE login identity ([7259092](https://github.com/DragonBishop/data_science_cluster/commit/7259092d54220df6a15cb5ce7899a1f3d3ae1407))
- [**breaking**] Split Cilium, the Gateway, OpenBao, SPIRE and Tekton into per-role folders and Kustomizations ([36c65bf](https://github.com/DragonBishop/data_science_cluster/commit/36c65bf2e0317874bd623ec895b259f3ab80279d))
- *(flux)* Remove healthChecks from Kustomizations that wait ([556c77b](https://github.com/DragonBishop/data_science_cluster/commit/556c77b5a792147017911b1c9bf2cf85dd7d0674))
- *(openbao)* [**breaking**] Rename the database role postgres-app-role to ds-app-role ([850aea2](https://github.com/DragonBishop/data_science_cluster/commit/850aea21f004d53ab419fc72ec969e1022459074))

### 🧪 Testing

- Cache rendered manifests and parametrize the policy facts ([69be7be](https://github.com/DragonBishop/data_science_cluster/commit/69be7be0ee929cf2d7f7261838e96d2e159db3b8))
- *(metrics)* Verify Prometheus scrapes and Tekton telemetry ([e78c660](https://github.com/DragonBishop/data_science_cluster/commit/e78c660a152754cd7d757093a860a8968dd2e60f))
- *(gateway)* [**breaking**] Verify Grafana HTTPS routing in core-test ([6ee00b8](https://github.com/DragonBishop/data_science_cluster/commit/6ee00b8bc7336841ca5c4847a669f4a74b71417f))
- *(observability)* Verify log delivery through Loki ([c48fa05](https://github.com/DragonBishop/data_science_cluster/commit/c48fa05e9d5f93908fe5c5c43047df75bd7b89db))
- Drop redundant manifest and release checks ([0d904bd](https://github.com/DragonBishop/data_science_cluster/commit/0d904bd8987c0d3d0814e345ec47e258dc34fb13))
- *(core-test)* Add Zot integration task ([e5b2c51](https://github.com/DragonBishop/data_science_cluster/commit/e5b2c51c50c65902eaee829b8bfdfabc70e24eed))

### 📦 Dependencies

- *(deps)* Update mishakav/pytest-coverage-comment action to v1.13.1 ([c824b6d](https://github.com/DragonBishop/data_science_cluster/commit/c824b6dbe046d1edf98e45cccf74cbeb121fada7))
  - `MishaKav/pytest-coverage-comment` v1.13.0@9516bf7 → v1.13.1@4cfb48e
- *(deps)* Update cluster components ([2cbae91](https://github.com/DragonBishop/data_science_cluster/commit/2cbae91bb741fa4c7b2e6a1a4bf54a3ed66bae61))
  - `plugin-barman-cloud` 0.8.1 → 0.9.0
  - `seaweedfs` 4.52.0 → 4.53.0
- *(deps)* Update all non-major dependencies ([95dc8e6](https://github.com/DragonBishop/data_science_cluster/commit/95dc8e6b0ae3d0abdebbe4451fcf80e7917f1692))
  - `astral-sh/ruff-pre-commit` v0.17.4 → v0.17.5
  - `rvben/rumdl-pre-commit` v0.3.2 → v0.3.4
- *(deps)* Update cluster components ([53c7a44](https://github.com/DragonBishop/data_science_cluster/commit/53c7a44a8b9982411148837e14180993ab0ed552))
  - `cilium` 1.20.4 → 1.20.5
  - `openbao/openbao` 2.7.2 → 2.7.3
  - `openbao` 0.30.7 → 0.30.8
  - `cloudnative-pg` 0.29.1 → 0.29.2
  - `ghcr.io/cloudnative-pg/postgis` 18.6-3.7.0-system-trixie → 19.0-3.7.0-system-trixie
  - `seaweedfs` 4.53.0 → 4.54.0
  - `zot` 0.1.134 → 0.1.135
  - `tektoncd/operator` v0.81.3 → v0.82.0
  - `kube-prometheus-stack` 93.3.1 → 93.6.1
  - `loki` 7.6.0 → 7.7.0
  - `spire` 0.30.4 → 0.31.0
- *(deps)* Update flux to v2.10.1 ([c36982e](https://github.com/DragonBishop/data_science_cluster/commit/c36982e328f18ed77ab218cb23bb604daf49750d))
  - `fluxcd/flux2` v2.10.0@3fa784e → v2.10.1@23dcfe9
  - `fluxcd/flux2` v2.10.0 → v2.10.1
  - `ghcr.io/fluxcd/source-controller` v1.10.1 → v1.10.2
  - `ghcr.io/fluxcd/kustomize-controller` v1.10.1 → v1.10.2
  - `ghcr.io/fluxcd/helm-controller` v1.7.1 → v1.7.2
  - `ghcr.io/fluxcd/notification-controller` v1.10.0 → v1.10.1
  - `ghcr.io/fluxcd/flux-cli` v2.10.0 → v2.10.1
- *(deps)* Update github actions ([62da3a0](https://github.com/DragonBishop/data_science_cluster/commit/62da3a05b8fbb63d82506dd6e0a1e33f3831ee87))
  - `tektoncd/cli` v0.46.2 → v0.47.0
  - `semgrep/semgrep` 1.184.0 → 1.185.0
- *(deps)* Lock file maintenance ([32734cf](https://github.com/DragonBishop/data_science_cluster/commit/32734cfc1c5710f5511f7a204ef776facec2d46a))
  - `ansible` 14.5.0 → 14.6.0
  - `ansible-compat` 26.10.0 → 26.11.0
  - `ansible-core` 2.21.5 → 2.21.6
  - `ansible-lint` 26.10.1 → 26.11.0
  - `bracex` 3.2 → 3.2.3
  - `click` 8.5.0 → 8.5.1
  - `filelock` 4.2.4 → 4.2.10
  - `ipython` 9.17.1 → 9.18.1
  - `jsonpatch` 1.38 → 1.47
  - `jsonpointer` 3.6 → 3.12
  - `kubernetes` 37.0.1 → 37.0.2
  - `markdown-it-py` 4.2.0 → 4.3.0
  - `molecule` 26.10.0 → 26.11.0
  - `mypy-extensions` 1.1.0 → 1.2.0
  - `oauthlib` 4.0.0 → 4.0.1
  - `pandas` 3.1.0 → 3.1.1
  - `pgiscluster` 0.3.1 → 0.4.0
  - `platformdirs` 4.14.0 → 4.14.5
  - `prek` 0.5.7 → 0.5.10
  - `psycopg` 3.3.6 → 3.3.9
  - `psycopg-binary` 3.3.6 → 3.3.9
  - `pydantic` 2.14.1 → 2.14.3
  - `pydantic-core` 2.50.1 → 2.50.4
  - `python-dateutil` 3.0.0 → 4.0.0
  - `pyzmq` 27.2.0 → 27.3.0
  - `ruff` 0.17.3 → 0.17.5
  - `sqlalchemy` 2.1.6 → 2.1.8
  - `tornado` 6.6 → 6.6.1
  - `typing-inspection` 0.4.4 → 0.4.5
  - `wcmatch` 11.2 → 12.0.3
- *(deps)* Update python-copier-template-ds to v2.3.1 ([b3442a6](https://github.com/DragonBishop/data_science_cluster/commit/b3442a62108cdef0c863aada4df8a9756cdf6829))
  - `python-copier-template-ds` v2.3.0 → v2.3.1
  - `pytest` >=9.1.1 → >=9.2.0
  - `prek` >=0.5.7 → >=0.5.10
  - `ruff` >=0.17.2 → >=0.17.4
  - `MishaKav/pytest-coverage-comment` - → v1.13.0@9516bf7
  - `pytest-cov` - → >=7.1.0
- *(deps)* Update all non-major dependencies ([2a211a7](https://github.com/DragonBishop/data_science_cluster/commit/2a211a786bfba498cabd4105a9b768749bd0dafc))
  - `astral-sh/ruff-pre-commit` v0.17.5 → v0.17.6
  - `rvben/rumdl-pre-commit` v0.3.4 → v0.3.5

### ⚙️ Miscellaneous Tasks

- *(postgres)* Remove the Tekton Results database and role tombstones ([e895c29](https://github.com/DragonBishop/data_science_cluster/commit/e895c29d4145d5d0b97d019615826740b81b0368))
- Drop persisted checkout credentials and scope the release token ([d62b009](https://github.com/DragonBishop/data_science_cluster/commit/d62b0097e266a2cbf77d110ccdf10319711c006f))
- Remove the coverage tooling and the unused SPIRE agent pin ([d28031f](https://github.com/DragonBishop/data_science_cluster/commit/d28031fcab378d77fbed219ac486d0579a50a240))
- Move standalone checks from Tekton to GitHub Actions ([874aa5b](https://github.com/DragonBishop/data_science_cluster/commit/874aa5b39325f0863294b2ff4cded6ef9d79aa46))
- Run Tekton checks after cluster bootstrap ([42eaef7](https://github.com/DragonBishop/data_science_cluster/commit/42eaef7d8966b1ab7dac226d04f3e5a3c4147341))
- *(renovate)* Track workflow and cluster pins ([5a5459c](https://github.com/DragonBishop/data_science_cluster/commit/5a5459c9d33da6bc876b19f75a6ddbf0b46235e8))
- Clarify OpenBao and cluster config comments ([0314d72](https://github.com/DragonBishop/data_science_cluster/commit/0314d7292538608cfc4a9826f07a5c159c6956a5))
- *(postgres)* Remove the legacy core_test role cleanup ([28f1277](https://github.com/DragonBishop/data_science_cluster/commit/28f1277448645d3790b9ac9050da0b2dcd7a1a2e))

## [2.6.0](https://github.com/DragonBishop/data_science_cluster/compare/v2.5.0...v2.6.0) - 2026-11-14

### 🚀 Features

- *(openbao)* Use Raft storage, static auto-unseal and scheduled snapshots ([aa11e30](https://github.com/DragonBishop/data_science_cluster/commit/aa11e30049798530a1d02a00a0540266b0b74626))
- *(cluster)* Add Postgres standby and compress base backups ([10563ae](https://github.com/DragonBishop/data_science_cluster/commit/10563aeb1c975e976be8298e8e2fb28b9509a98a))
- *(preflight)* Install host CLIs from package repositories ([9bbd372](https://github.com/DragonBishop/data_science_cluster/commit/9bbd3721aad717cbcf3942107c8bec58f39a6d30))

### 🐛 Bug Fixes

- *(k3s)* Allow signals between stacked AppArmor container labels ([09289fe](https://github.com/DragonBishop/data_science_cluster/commit/09289fe09790cb16db399e2d94d5dda17fc59119))
- *(firewall)* Read firewalld state with sudo ([75e94a2](https://github.com/DragonBishop/data_science_cluster/commit/75e94a29059cce144799dc2035473181d0396be0))
- *(k3s)* Leave Gateway API CRDs to Flux ([6d83510](https://github.com/DragonBishop/data_science_cluster/commit/6d83510d19e4e7d34d0dfc48e320c453d542e25a))
- *(openbao)* Report generated credentials when provisioning fails ([3aa345e](https://github.com/DragonBishop/data_science_cluster/commit/3aa345e798db6e6bca32b0ea0787141d8dc14f4e))

### 📚 Documentation

- *(openbao)* Document external credential custody and recovery ([91e7b93](https://github.com/DragonBishop/data_science_cluster/commit/91e7b93de4cd8e889311a94854d9e224db4df603))
- Correct stale descriptions and rewrite prose for readability ([a02490b](https://github.com/DragonBishop/data_science_cluster/commit/a02490b51ae1f38019d187621a91b5802dadd9a4))

### ♻️ Refactor

- *(tekton)* Remove Results and complete OpenBao snapshot configuration ([068f6cd](https://github.com/DragonBishop/data_science_cluster/commit/068f6cd992019bc8d6d0137018f8f674b1e15aa9))
- *(openbao)* Remove GPG keyfiles from bootstrap ([b9a6340](https://github.com/DragonBishop/data_science_cluster/commit/b9a63406f35f737233db3eaf131bbb0e6c587b36))

### 📦 Dependencies

- *(deps)* Update cluster components ([553f99c](https://github.com/DragonBishop/data_science_cluster/commit/553f99ceaedd4f332e4ab1ee5e259ea8d62c0ced))
  - `openbao` 0.30.6 → 0.30.7
  - `ghcr.io/openbao/openbao-plugin-secrets-aws` v0.3.2 → v0.3.3
  - `secrets-store-csi-driver` 1.6.1 → 1.6.2
  - `ghcr.io/cloudnative-pg/postgis` 18.6-3.6.4-system-trixie → 18.6-3.7.0-system-trixie
  - `seaweedfs` 4.51.0 → 4.52.0
  - `tektoncd/operator` v0.81.2 → v0.81.3
  - `alpine/k8s` 1.37.1 → 1.37.2
  - `registry.k8s.io/pause` 3.10.1 → 3.10.2
  - `spiffe/spire` 1.15.5 → 1.16.0
- *(deps)* Update github actions ([ca71d4b](https://github.com/DragonBishop/data_science_cluster/commit/ca71d4bbf62a906547093003e75d89f833ead5c4))
  - `opentofu/opentofu` v1.13.2 → v1.13.9
  - `semgrep/semgrep` 1.182.1 → 1.184.0
- *(deps)* Update pre-commit hook astral-sh/ruff-pre-commit to v0.17.4 ([a914c5a](https://github.com/DragonBishop/data_science_cluster/commit/a914c5a35684ebcef1fc6fba9b1af7a8407ea28e))
  - `astral-sh/ruff-pre-commit` v0.17.3 → v0.17.4

### ⚙️ Miscellaneous Tasks

- *(e2e)* Bootstrap on bare Ubuntu and Fedora VMs ([053c90e](https://github.com/DragonBishop/data_science_cluster/commit/053c90e88a01ef5895c3d46d6681519317ab9d0b))
- Install the Flux CLI version gotk-components pins ([b0292b0](https://github.com/DragonBishop/data_science_cluster/commit/b0292b0249506589e4b7f0c80bf329c0f83019ad))

## [2.5.0](https://github.com/DragonBishop/data_science_cluster/compare/v2.4.1...v2.5.0) - 2026-11-04

### 🚀 Features

- *(cluster)* Track PostGIS image updates and document recovery ([684602f](https://github.com/DragonBishop/data_science_cluster/commit/684602fc57ef94f4021be40cb91505d947b2e812))
- *(ansible)* Upgrade k3s to the pinned version and refuse downgrades ([427024f](https://github.com/DragonBishop/data_science_cluster/commit/427024f3f672892ab8450d9866ad19de4229d74d))
- *(postgres)* Bootstrap postgres-cluster from the backup archive ([094148b](https://github.com/DragonBishop/data_science_cluster/commit/094148b6160d9c4a179be1926718182b8f0285be))
- *(tekton)* Restart Tekton Results when its database login rotates ([ca126ab](https://github.com/DragonBishop/data_science_cluster/commit/ca126abfb0ece8c68e8dfa4d2d0e2e8f5f72dc45))

### 🐛 Bug Fixes

- *(bash)* Halt stop and uninstall when cluster state can't be read ([95e713c](https://github.com/DragonBishop/data_science_cluster/commit/95e713c448e6efa6d738e464b0b9cee50ccbff81))
- *(tekton)* Run core-test's openssl steps on the PostGIS image ([ec87ccd](https://github.com/DragonBishop/data_science_cluster/commit/ec87ccd5706239b3a1effc98562bef7a1f316ed8))

### 📚 Documentation

- Describe the database Kustomizations and reinstall continuity ([101b09c](https://github.com/DragonBishop/data_science_cluster/commit/101b09cc6ba6a037e8bd5268b815bb71557bb55c))

### 📦 Dependencies

- *(deps)* Update all non-major dependencies ([4aabc18](https://github.com/DragonBishop/data_science_cluster/commit/4aabc18d7d6453aa36eaf9a8f6bc31d28932a2b1))
  - `astral-sh/setup-uv` v10.3.1@18d369b → v10.3.2@07a047e
  - `actions/setup-python` v7.0.0@5fda3b9 → v7.1.0@6d4fd22
  - `semgrep/semgrep` 1.182.0 → 1.182.1
  - `MishaKav/pytest-coverage-comment` v1.12.3@9ee59af → v1.12.5@93af7d8
  - `astral-sh/ruff-pre-commit` v0.17.1 → v0.17.2
  - `cilium` 1.20.3 → 1.20.4
  - `cert-manager` v1.21.2 → v1.21.3
- *(deps)* Lock file maintenance ([86885ba](https://github.com/DragonBishop/data_science_cluster/commit/86885bad86f7d7a58feb2e9a7b69f41340c74b8f))
  - `ansible-compat` 26.9.0 → 26.10.0
  - `ansible-lint` 26.9.0 → 26.10.1
  - `bracex` 3.1 → 3.2
  - `certifi` 2026.7.22 → 2026.10.23
  - `coverage` 7.16.2 → 7.17.0
  - `filelock` 4.1.1 → 4.2.4
  - `jsonpatch` 1.35 → 1.37
  - `jsonpointer` 3.2.1 → 3.5
  - `molecule` 26.9.0 → 26.10.0
  - `multidict` 7.1.0 → 7.2.1
  - `pandas` 3.0.6 → 3.1.0
  - `pgiscluster` 0.2.0 → 0.3.1
  - `platformdirs` 4.13.0 → 4.13.5
  - `pluggy` 1.6.0 → 1.7.0
  - `prek` 0.5.5 → 0.5.7
  - `pycparser` 3.11 → 3.12
  - `python-dateutil` 2.9.0.post0 → 3.0.0
  - `ruff` 0.17.0 → 0.17.2
  - `sqlalchemy` 2.1.4 → 2.1.6
  - `tornado` 6.5.10 → 6.6
  - `wcmatch` 11.1 → 11.2
  - `wcwidth` 0.9.2 → 0.9.4
- *(deps)* Update dependency kubernetes/kubernetes to v1.37.2 ([34022a7](https://github.com/DragonBishop/data_science_cluster/commit/34022a74da835b62ea62f631b82c3197586d558f))
  - `kubernetes/kubernetes` v1.37.1 → v1.37.2
- *(deps)* Update python-copier-template-ds to v2.3.0 ([6de642c](https://github.com/DragonBishop/data_science_cluster/commit/6de642c65e3d6a4585a30c739ae08bc5ef0027c6))
  - `python-copier-template-ds` v2.2.0 → v2.3.0
  - `prek` >=0.5.5 → >=0.5.7
  - `ruff` >=0.17.0 → >=0.17.2
- *(deps)* Update dependency k3s-io/k3s to v1.37.2+k3s1 ([2155eb1](https://github.com/DragonBishop/data_science_cluster/commit/2155eb15bac554bb385477a82d5c18f3d1c9d319))
  - `k3s-io/k3s` v1.37.1+k3s1 → v1.37.2+k3s1
- *(deps)* Update cluster components ([1d56a52](https://github.com/DragonBishop/data_science_cluster/commit/1d56a522bdf65e20bd3e90301e66d27c1d19dc6f))
  - `openbao/openbao` 2.7.1 → 2.7.2
  - `openbao` 0.30.4 → 0.30.6
  - `trust-manager` v0.25.0 → v0.26.0
- *(deps)* Update all non-major dependencies ([e6ec8c2](https://github.com/DragonBishop/data_science_cluster/commit/e6ec8c2e76f8715e372a4084fbb8b8d0195c08ae))
  - `astral-sh/ruff-pre-commit` v0.17.2 → v0.17.3
  - `rvben/rumdl-pre-commit` v0.3.0 → v0.3.2
- *(deps)* Lock file maintenance ([432698e](https://github.com/DragonBishop/data_science_cluster/commit/432698e1673f217f65466e83dd9b6c4d3f30ba4d))
  - `jsonpatch` 1.37 → 1.38
  - `jsonpointer` 3.5 → 3.6
  - `platformdirs` 4.13.5 → 4.14.0
  - `pytest` 9.1.1 → 9.2.0
  - `ruff` 0.17.2 → 0.17.3
  - `tzdata` 2026.5 → 2026.6
- *(deps)* Update github actions ([33b5aa6](https://github.com/DragonBishop/data_science_cluster/commit/33b5aa61c32418b65c1d8e016b77f93726d53dea))
  - `astral-sh/setup-uv` v10.3.2@07a047e → v10.3.3@68559e9
  - `MishaKav/pytest-coverage-comment` v1.12.5@93af7d8 → v1.13.0@9516bf7

## [2.4.1](https://github.com/DragonBishop/data_science_cluster/compare/v2.4.0...v2.4.1) - 2026-11-01

### 🐛 Bug Fixes

- Prevent CSI token expiry from revoking backup credentials (#76) ([a85ec76](https://github.com/DragonBishop/data_science_cluster/commit/a85ec76e7730a73ea8db55e74b09121e6f68be97))
- *(cert-manager)* Restrict issuer token requests (#78) ([9a9ccc6](https://github.com/DragonBishop/data_science_cluster/commit/9a9ccc6d976263aad6d508910845863dbdc62ca0))
- *(firewall)* Narrow Fedora host exposure ([09290d2](https://github.com/DragonBishop/data_science_cluster/commit/09290d202fcd5d15f1bce1c46b8dd825d15ca011))
- *(gateway)* Use cluster.internal for shared TLS ([f8d10e5](https://github.com/DragonBishop/data_science_cluster/commit/f8d10e5de924c298ddb70dc091ad29a3d3ba4d92))
- *(gateway)* Require namespace approval for routes ([c96a8d6](https://github.com/DragonBishop/data_science_cluster/commit/c96a8d6e0fd1e1341e363e1c338f54351bf861dc))
- *(network)* Require receiver permission for Gateway traffic ([5cd76d9](https://github.com/DragonBishop/data_science_cluster/commit/5cd76d913db7cf976fd20932f40537e5a2bbf275))
- *(pki)* Constrain the shared certificate signing profile ([9782247](https://github.com/DragonBishop/data_science_cluster/commit/97822476b59a9721c5740f74da1b8bc61e4e7951))
- *(security)* Remove cached OpenBao login and consolidate access policy ([2a93e8e](https://github.com/DragonBishop/data_science_cluster/commit/2a93e8ea42da5ba826a1952576c41cceebde6926))
- *(openbao)* Verify PostgreSQL server certificates ([f12a1a3](https://github.com/DragonBishop/data_science_cluster/commit/f12a1a378740aaa7f02f1e741e0b11460fa8a7ad))
- *(postgres)* Scope workload data access to its database ([674d8f0](https://github.com/DragonBishop/data_science_cluster/commit/674d8f0a059fe9a291509ff523c50910b96cb68f))
- *(seaweedfs)* Remove cluster-wide pod permissions ([e73cddb](https://github.com/DragonBishop/data_science_cluster/commit/e73cddb5ecb8508e3b231b5f5bfe91bfdd196d26))
- *(csi)* Use kubelet tokens for OpenBao mounts ([c2ee98e](https://github.com/DragonBishop/data_science_cluster/commit/c2ee98e453bb67bb230e531631f2d150faa424e1))

### 📚 Documentation

- *(policy)* Clarify security rules and certificate ownership ([fadd489](https://github.com/DragonBishop/data_science_cluster/commit/fadd48981b5579583122930cf2eafbfc54074a24))

### ♻️ Refactor

- *(tests)* Simplify cluster integration verification ([9f05a53](https://github.com/DragonBishop/data_science_cluster/commit/9f05a538c2eff84c589052f58bad079cb9efbb42))

## [2.4.0](https://github.com/DragonBishop/data_science_cluster/compare/v2.3.0...v2.4.0) - 2026-10-30

### 🚀 Features

- *(preflight)* Print install and fix commands for missing tools and rules ([5612839](https://github.com/DragonBishop/data_science_cluster/commit/561283961a613327b05bf63cdb7832120833b7a0))
- *(openbao)* Remove the rotate-credentials CronJob ([5816342](https://github.com/DragonBishop/data_science_cluster/commit/581634228f88d7d51c00700e5660e815c1731a16))
- *(openbao)* Run the CSI provider and download the secrets-aws plugin ([58a200b](https://github.com/DragonBishop/data_science_cluster/commit/58a200bef86b1fc2b9cea9a9604bc74e24d6010a))
- *(secrets-store-csi-driver)* Install the Secrets Store CSI driver ([e174f8e](https://github.com/DragonBishop/data_science_cluster/commit/e174f8e4b2cd4645eceec369c723623d2e4f0be3))
- *(openbao)* Manage Barman's SeaweedFS key pairs and the CSI logins ([734cc58](https://github.com/DragonBishop/data_science_cluster/commit/734cc580fff6e79b744be6da2a47e75bd029d53f))
- *(barman-cloud)* Read Barman's S3 key pair through the CSI driver ([914c8a5](https://github.com/DragonBishop/data_science_cluster/commit/914c8a511e13f4e4d3a110613344e0ab28522cf7))
- *(tekton)* Read Results' database login through the CSI driver ([8adb0c5](https://github.com/DragonBishop/data_science_cluster/commit/8adb0c56c6329c2526abb304847866bfcbf79863))

### 🐛 Bug Fixes

- *(ansible)* Apply the baseline network policy before the workloads installed ahead of Flux ([7b40d95](https://github.com/DragonBishop/data_science_cluster/commit/7b40d95294c01edefece43c1261ad01f6a0e2868))
- *(e2e)* Stabilize OpenBao PKI and Postgres verification ([b818ded](https://github.com/DragonBishop/data_science_cluster/commit/b818ded5289e1ee8a5fce88bfc4dfbcb5e791da0))

### 📚 Documentation

- Document the in-agent Hubble CLI, preflight's install commands and GitHub App setup ([90934a8](https://github.com/DragonBishop/data_science_cluster/commit/90934a8491e9dfa54d51bb5442805afc8aa0a524))
- Describe login delivery through the Secrets Store CSI driver ([d892cc4](https://github.com/DragonBishop/data_science_cluster/commit/d892cc45ab09d2a4bc22a5cc791b2f5df90ecfab))

### ♻️ Refactor

- *(hubble)* Run the Hubble CLI inside the Cilium agent ([3ba4a92](https://github.com/DragonBishop/data_science_cluster/commit/3ba4a92e0b61091420c90d880bbbe341590f07ad))

## [2.3.0](https://github.com/DragonBishop/data_science_cluster/compare/v2.2.0...v2.3.0) - 2026-10-29

### 🚀 Features

- *(seaweedfs)* Serve HTTPS between master, filer, volume and S3 ([427fbd8](https://github.com/DragonBishop/data_science_cluster/commit/427fbd89ff2deffd241cfa60c85545a7d321022e))

### 🧪 Testing

- *(opentofu)* Check the cert auth roles and the SPIRE server role ([40a6d40](https://github.com/DragonBishop/data_science_cluster/commit/40a6d408a95931636583aefbacda951881abaa57))

### 📦 Dependencies

- *(deps)* Update all non-major dependencies (#66) ([ce032c5](https://github.com/DragonBishop/data_science_cluster/commit/ce032c56f35e2125d7efd2d5c407dae22824f49f))
  - `astral-sh/setup-uv` v10.3.0@1c37ad0 → v10.3.1@18d369b
  - `opentofu/opentofu` v1.13.1 → v1.13.2
  - `semgrep/semgrep` 1.180.0 → 1.182.0
  - `astral-sh/ruff-pre-commit` v0.17.0 → v0.17.1
  - `rvben/rumdl-pre-commit` v0.2.79 → v0.3.0
  - `cilium` 1.20.2 → 1.20.3
  - `openbao` 0.30.3 → 0.30.4

### ⚙️ Miscellaneous Tasks

- *(renovate)* Update README versions alongside their cluster-config pins (#72) ([72d1be4](https://github.com/DragonBishop/data_science_cluster/commit/72d1be4022b19efae94a95e256d7dc3c7e238192))

## [2.2.0](https://github.com/DragonBishop/data_science_cluster/compare/v2.1.0...v2.2.0) - 2026-10-28

### 🚀 Features

- *(trust-manager)* Publish the OpenBao CA bundles through trust-manager Bundles ([d52d704](https://github.com/DragonBishop/data_science_cluster/commit/d52d704c4ed5da38e391b86a9abf23ce06ec1455))
- *(postgres)* Sign the Postgres server certificate with its own CA ([715bba4](https://github.com/DragonBishop/data_science_cluster/commit/715bba451e65a26813f52403df4571d8fb0a3451))
- *(tekton)* Add the core-test Pipeline with the ca-bundles Task ([64dfecd](https://github.com/DragonBishop/data_science_cluster/commit/64dfecd3405931809d804df16fbec04cf4a6e2be))
- *(ansible)* Install cert-manager, trust-manager and OpenBao before Flux ([0d41d49](https://github.com/DragonBishop/data_science_cluster/commit/0d41d49e24a22a2bc23e724dd27632e844bd831e))
- *(spire)* Install SPIRE before Flux with its CA signed by OpenBao's root ([3735e41](https://github.com/DragonBishop/data_science_cluster/commit/3735e41682d0c557d0177ce8a5d5027817b111ca))
- *(flux)* Require SPIFFE mTLS between the Flux controllers ([d7e7506](https://github.com/DragonBishop/data_science_cluster/commit/d7e7506f26de9c97fedc8904293c9ec98c01c29b))
- *(seaweedfs)* Require mTLS on gRPC between master, filer, volume and S3 ([7b3ee38](https://github.com/DragonBishop/data_science_cluster/commit/7b3ee384107a2d979dc80819a3b06bd9f4091091))
- *(postgres)* Let core_test log in with its SVID ([749b20b](https://github.com/DragonBishop/data_science_cluster/commit/749b20b04ef396a99f9fc2765c2f8e984bcc5be7))
- *(spire)* Give core-test and rotate-credentials SVIDs ([48ca75b](https://github.com/DragonBishop/data_science_cluster/commit/48ca75bc3ce19a8989341ea0113f814c0617419f))
- *(openbao)* Replace ESO with SVID logins and a daily rotate-credentials CronJob ([4db0178](https://github.com/DragonBishop/data_science_cluster/commit/4db017884e640f823ea911a51bbf22a1c3ef2558))
- *(spire)* Close the server's metrics port and drop Prometheus's SPIFFE ID ([8ef6058](https://github.com/DragonBishop/data_science_cluster/commit/8ef6058b038d78d386dd5f6fbd1464267969f68d))

### 🐛 Bug Fixes

- *(renovate)* Track cluster-config pins through timestamped datasources ([5f52c32](https://github.com/DragonBishop/data_science_cluster/commit/5f52c324a90fce8093086a382a8ab68f594c35f7))

### 📚 Documentation

- Naming conventions and the new policy, file and namespace layout ([9ee1966](https://github.com/DragonBishop/data_science_cluster/commit/9ee196603cfd01b6a3f4fa3693703a05cef45305))
- Document the trust-base-first bootstrap and rotate-credentials in place of ESO ([b2004fe](https://github.com/DragonBishop/data_science_cluster/commit/b2004fe896ff86296a461853737d91f8e25877b1))

### ♻️ Refactor

- Standardize PostgreSQL names and reorganize Tekton resources ([24647f1](https://github.com/DragonBishop/data_science_cluster/commit/24647f1d7497122c2776ca86c44c00a582b88f4a))
- *(cluster-config)* Drop GATEWAY_API_VERSION ([77d7ac3](https://github.com/DragonBishop/data_science_cluster/commit/77d7ac3122244622ba2b8831d0d245d10c7637f6))
- *(flux)* One policy file per namespace and role-based file names ([e5da2a4](https://github.com/DragonBishop/data_science_cluster/commit/e5da2a4979c9dab047a82f1fcc4af74ba669c9cf))
- *(tekton)* Split Tekton into the tekton, tekton-triggers and tekton-pipelines namespaces ([29c7524](https://github.com/DragonBishop/data_science_cluster/commit/29c75246c0e0101ffd5ae00681136593f8cd70d3))
- *(seaweedfs)* Move SeaweedFS into its own namespace with its own OpenBao login ([725d7a9](https://github.com/DragonBishop/data_science_cluster/commit/725d7a9850c5e4d5d05da66dea926b48d4604983))
- *(eso)* Refresh the Tekton Results database login daily and drop the app login ([d13648a](https://github.com/DragonBishop/data_science_cluster/commit/d13648aa0feaa2b6d5947f2538f3989acf265ee2))
- *(ansible)* Substitute values with flux envsubst and parse OpenBao output once ([51b6a71](https://github.com/DragonBishop/data_science_cluster/commit/51b6a71f4bacdab2f65e461b1e156d13c3818b34))

### 🧪 Testing

- *(molecule)* Check cluster-config drift on the live full-playbook install ([972901a](https://github.com/DragonBishop/data_science_cluster/commit/972901aa8d7dcee6c3d5299d4a8432b31bf52c2b))
- *(molecule)* Template the trust base charts and check SPIRE's CA and Flux adoption ([1a8c9a2](https://github.com/DragonBishop/data_science_cluster/commit/1a8c9a2128c9c047d3e5287141bd8ae77477aadb))

### 📦 Dependencies

- *(deps)* Upgrade Flux from v2.9.6 to v2.10.0 ([9d8ce66](https://github.com/DragonBishop/data_science_cluster/commit/9d8ce66ba3c112402ca239a2cc893d3f47701a49))
  - `fluxcd/flux2` v2.9.6@b9c1792 → v2.10.0@3fa784e
  - `ghcr.io/fluxcd/source-controller` v1.9.6 → v1.10.1
  - `ghcr.io/fluxcd/kustomize-controller` v1.9.6 → v1.10.1
  - `ghcr.io/fluxcd/helm-controller` v1.6.5 → v1.7.1
  - `ghcr.io/fluxcd/notification-controller` v1.9.4 → v1.10.0
  - `fluxcd/flux2` v2.9.6 → v2.10.0

### ⚙️ Miscellaneous Tasks

- *(bash)* Run the host scripts with env bash ([33888f1](https://github.com/DragonBishop/data_science_cluster/commit/33888f1aa4c270d0863ae4b5223af2efb6d42bee))

## [2.1.0](https://github.com/DragonBishop/data_science_cluster/compare/v2.0.0...v2.1.0) - 2026-10-23

### 🚀 Features

- *(cilium)* Receivers name every caller, from their own namespace too ([6d26f75](https://github.com/DragonBishop/data_science_cluster/commit/6d26f750b35ab578e9e1719a2fecd043dee358af))
- *(devcontainer)* Clone the repository from origin and pin the host tools ([78a1bf1](https://github.com/DragonBishop/data_science_cluster/commit/78a1bf177a06857d40d051015dc9f3f7eaf3c6e0))

### 🐛 Bug Fixes

- Set SeaweedFS resources and raise Cilium and OpenBao requests ([6002f18](https://github.com/DragonBishop/data_science_cluster/commit/6002f18a6d5e6012ae2a27cb912056e2c84d3226))
- *(ansible-lint)* Lint the collection offline from the repository root ([2cd2842](https://github.com/DragonBishop/data_science_cluster/commit/2cd2842560c1233a80c8adb83ef39f37bbbb0cf2))
- *(cilium)* Keep the API port in cluster-default a string ([45d6cbd](https://github.com/DragonBishop/data_science_cluster/commit/45d6cbd63ec0fa33105dcafc3de07deb9ebf9856))
- *(start-cluster)* Wait for OpenBao to answer before unsealing ([1d4f986](https://github.com/DragonBishop/data_science_cluster/commit/1d4f9868be127f120171ee65c6c6732f6d096fbc))

### 📚 Documentation

- *(ansible)* Ready the collection for Galaxy ([67a25ff](https://github.com/DragonBishop/data_science_cluster/commit/67a25ffe56225bc3eeb9bebb0518f7f907ce6f62))
- *(cilium)* Document the baseline and one policy per namespace ([b6b9f15](https://github.com/DragonBishop/data_science_cluster/commit/b6b9f153af23ff688c1d28e2c58c62e62c199930))
- *(readme)* Rewrite and restructure README.md for clarity and organization ([3b96bd1](https://github.com/DragonBishop/data_science_cluster/commit/3b96bd1b552bb8b1fb7c819ba64c438fe2bb4ddc))
- *(backups-restore)* Split off documentation for backups and restoration process ([4c127be](https://github.com/DragonBishop/data_science_cluster/commit/4c127be95c4985e377de0e0b858b17ddcca97cf3))
- *(installation)* Update installation guide to match recent repo updates, split verification off into separate doc. ([3a0db6e](https://github.com/DragonBishop/data_science_cluster/commit/3a0db6eb35315d2afe1959b39abcf2ee4b42a52d))
- *(troubleshooting)* Update external source policy references to reflect flux-system changes and clarify TLS mismatch resolution steps ([169a11a](https://github.com/DragonBishop/data_science_cluster/commit/169a11a9289900bcbbded5d6bd7e74e2041e26d8))
- *(repository-structure)* Update file descriptions and repository tree. ([a21868a](https://github.com/DragonBishop/data_science_cluster/commit/a21868ac4821ad57eeedc13c0bfb987b17d27b46))
- *(operations)* Split off comprehensive operations guide for cluster management ([9261083](https://github.com/DragonBishop/data_science_cluster/commit/92610838d4659350d1b639d45b1f8201faa8bfd1))

### ♻️ Refactor

- *(ansible)* Rename the collection to dragonbishop.cluster ([12a94e8](https://github.com/DragonBishop/data_science_cluster/commit/12a94e851b7212717b3847c43bd9e89aa58ad4a5))
- *(ansible)* Move the playbook, its variables and the full-playbook scenario into the collection ([1305376](https://github.com/DragonBishop/data_science_cluster/commit/1305376dfd4777c8473abae312fe0aaf17d97821))
- *(cilium)* Name each policy after its workload ([6ebd09a](https://github.com/DragonBishop/data_science_cluster/commit/6ebd09a4cb9f4644a261719ffd4002656b175e0c))
- *(just)* Open db-connect through kubectl cnpg psql ([601ac5f](https://github.com/DragonBishop/data_science_cluster/commit/601ac5f4f3fcf4d18cdbc6f3294df417b4718497))

### 🧪 Testing

- *(opentofu)* Add mocked plan tests for terraform/openbao ([a08a95c](https://github.com/DragonBishop/data_science_cluster/commit/a08a95c4965c8ea8babacfa4df3bdbeba92d5f75))

### 📦 Dependencies

- *(deps)* Update python-copier-template-ds to v2.0.0 ([8876233](https://github.com/DragonBishop/data_science_cluster/commit/8876233234db5a9490adbb8f3cc9c7134780609f))
  - `python-copier-template-ds` v1.7.2 → v2.0.0
  - `actions/checkout` v6 → v6.1.0@d23441a
  - `astral-sh/setup-uv` v7 → v7.6.0@37802ad
  - `actions/setup-python` v6 → v6.3.0@ece7cb0
  - `amannn/action-semantic-pull-request` v6 → v6.1.1@48f2562
  - `actions/create-github-app-token` v3 → v3.3.0@64ab729
  - `googleapis/release-please-action` v5 → v5.0.0@45996ed
  - `orhun/git-cliff-action` v4 → v4.9.1@a9a9552
  - `MishaKav/pytest-coverage-comment` main → v1.12.3@9ee59af
- *(deps)* Update python-copier-template-ds to v2.1.0 ([7e3aacc](https://github.com/DragonBishop/data_science_cluster/commit/7e3aacc2efb68a1693666e6e9187c6b3792f425d))
  - `python-copier-template-ds` v2.0.0 → v2.1.0
- *(deps)* Update actions/checkout action to v7 ([9c1eaa4](https://github.com/DragonBishop/data_science_cluster/commit/9c1eaa47e453b52c2d685161a8a7cde5763a7d46))
  - `actions/checkout` v6.1.0@d23441a → v7.0.1@3d3c42e
- *(deps)* Update actions/setup-python action to v7 ([42b6e0e](https://github.com/DragonBishop/data_science_cluster/commit/42b6e0ea127ac34956310cf6b49735c9ffb4f762))
  - `actions/setup-python` v6.3.0@ece7cb0 → v7.0.0@5fda3b9
- *(deps)* Update all non-major dependencies ([a23e0ce](https://github.com/DragonBishop/data_science_cluster/commit/a23e0cec0d698f6c4aa3fd740b5d4cf741734b16))
  - `python` 3.14.7-slim → 3.14.8-slim
  - `opentofu/opentofu` 1.12.6 → v1.13.1
  - `astral-sh/ruff-pre-commit` v0.16.5 → v0.17.0
  - `rvben/rumdl-pre-commit` v0.2.62 → v0.2.79
- *(deps)* Update astral-sh/setup-uv action to v10 ([d8b8009](https://github.com/DragonBishop/data_science_cluster/commit/d8b8009ce708a651aac761ef763f937cf74bacac))
  - `astral-sh/setup-uv` v7.6.0@37802ad → v10.3.0@1c37ad0
- *(deps)* Lock file maintenance ([dd49129](https://github.com/DragonBishop/data_science_cluster/commit/dd49129c90f6f45c75746eebfbc534543a2c6368))
  - `aiohttp` 3.14.3 → 3.14.5
  - `ansible-compat` 26.8.0 → 26.9.0
  - `black` 26.10.0 → 26.10.1
  - `bracex` 3.0.1 → 3.1
  - `charset-normalizer` 3.5.1 → 3.5.2
  - `coverage` 7.16.0 → 7.16.2
  - `cryptography` 50.0.1 → 50.0.2
  - `filelock` 4.0.12 → 4.1.1
  - `geopandas` 1.1.4 → 1.2.0
  - `idna` 3.19 → 3.20
  - `iniconfig` 2.3.0 → 2.3.1
  - `jsonpatch` 1.33 → 1.35
  - `jsonpointer` 3.1.1 → 3.2.1
  - `kubernetes` 36.0.3 → 37.0.1
  - `markupsafe` 3.0.3 → 3.0.4
  - `molecule` 26.8.0 → 26.9.0
  - `multidict` 6.8.0 → 7.1.0
  - `numpy` 2.5.3 → 2.5.4
  - `oauthlib` 3.3.1 → 4.0.0
  - `pandas` 3.0.5 → 3.0.6
  - `platformdirs` 4.12.4 → 4.13.0
  - `prek` 0.5.2 → 0.5.5
  - `propcache` 0.5.2 → 0.5.4
  - `psycopg` 3.3.5 → 3.3.6
  - `psycopg-binary` 3.3.5 → 3.3.6
  - `pycparser` 3.0 → 3.11
  - `rpds-py` 2026.6.3 → 2026.9.1
  - `ruff` 0.16.6 → 0.17.0
  - `shapely` 2.1.2 → 2.2.0
  - `sqlalchemy` 2.0.52 → 2.1.4
  - `tzdata` 2026.3 → 2026.5
  - `urllib3` 2.7.0 → 2.8.0
  - `wcmatch` 11.0.1 → 11.1
  - `yarl` 1.24.5 → 1.25.1

### ⚙️ Miscellaneous Tasks

- Sync copier template to rebuilt v2.0.0 ([44adcca](https://github.com/DragonBishop/data_science_cluster/commit/44adcca6c9ca72eda2d7c6425098e9f5eee2ffb4))
- Skip tests and e2e on release-only PRs ([570e450](https://github.com/DragonBishop/data_science_cluster/commit/570e45052d1199ee22ea9f72bd2d5e0f150b57c4))
- Pin every GitHub Action to a commit SHA ([cb08a8e](https://github.com/DragonBishop/data_science_cluster/commit/cb08a8ee9b122f12b2397864caa7c05a1d002b3a))
- Gate e2e on cluster changes so bootstrap can be required ([1f6c7e9](https://github.com/DragonBishop/data_science_cluster/commit/1f6c7e9131090de8b110485ddc9daf85e0771edd))
- *(renovate)* Track cluster-config versions ([5ae90bc](https://github.com/DragonBishop/data_science_cluster/commit/5ae90bc8ec275cff52fdaf26d6d263724d13c4d5))
- *(renovate)* Record the copier template's full git URL ([2d61171](https://github.com/DragonBishop/data_science_cluster/commit/2d6117166d14464889d0aea523c1bf7e6676b32f))
- Remove gateway_api_version from cluster_config ([b75c0d1](https://github.com/DragonBishop/data_science_cluster/commit/b75c0d1d377459f7dd013d77ea0eeea6871a54c9))
- *(opentofu)* Update the host version to 1.13.1 ([29713a1](https://github.com/DragonBishop/data_science_cluster/commit/29713a141da9b6df6277fd32939c8683affcd418))
- *(release)* Generate the collection's CHANGELOG.md with git-cliff ([dd1f025](https://github.com/DragonBishop/data_science_cluster/commit/dd1f025ec7f20ce7a9f9b9570392f0468946da6e))
- *(tekton)* Drop the network-checks Pipeline scaffold ([163c51d](https://github.com/DragonBishop/data_science_cluster/commit/163c51d131acd372bf4a7b0b1bab700ee14817af))
- *(uv)* Add a notebook dependency group for the Jupyter kernel ([9dc67c5](https://github.com/DragonBishop/data_science_cluster/commit/9dc67c5c34e893082b0f6161d3c2089e06f86331))
- *(git-cliff)* Link commit hashes and versions in changelogs ([271c442](https://github.com/DragonBishop/data_science_cluster/commit/271c4421bb6b5dfe5b75254ec53716550425de51))

## [2.0.0](https://github.com/DragonBishop/data_science_cluster/compare/v1.2.0...v2.0.0) - 2026-10-12

### 🚀 Features

- Add CILIUM_HELM_RETRIES configuration for Helm installation retries ([d374f63](https://github.com/DragonBishop/data_science_cluster/commit/d374f63d3f425e859cdf2db53d5ed409c10f5047))
- [**breaking**] Replace Vault with OpenBao ([db20bd2](https://github.com/DragonBishop/data_science_cluster/commit/db20bd2a5a771891dc4af618d01101031e06595d))
- [**breaking**] Replace Vault Secrets Operator with External Secrets Operator ([54e0465](https://github.com/DragonBishop/data_science_cluster/commit/54e0465cee3059ab4bc1ef3d597cc8c95de80a94))
- *(network)* [**breaking**] Apply a default-deny baseline with named additional policies ([77e0c11](https://github.com/DragonBishop/data_science_cluster/commit/77e0c11ca08164805ba0ec758bc352c8ce4014e0))
- *(preflight)* Enhance kubectl checks and version validation in preflight script ([485a938](https://github.com/DragonBishop/data_science_cluster/commit/485a938d25fb7ad2c3613e688fa431108ea9210d))
- *(tekton)* Add Tekton results database and update kustomization ([51f6038](https://github.com/DragonBishop/data_science_cluster/commit/51f60386ffea718d48ffcf342c516114e3f4988b))
- *(tofu)* Add Tekton results role and policy for database access ([954129e](https://github.com/DragonBishop/data_science_cluster/commit/954129ee14f14c6ba03ec69e26822eb3380d07ac))
- *(tekton)* Add Tekton Results secrets and configuration for OpenBao integration ([d4ea2c5](https://github.com/DragonBishop/data_science_cluster/commit/d4ea2c54b5df4f2c63466f150afffb25e919e0bb))
- *(tekton)* Add TLS certificate configuration for Tekton Results API ([a2b4e70](https://github.com/DragonBishop/data_science_cluster/commit/a2b4e70bd3cafa9f4ba7de3187234248e684f5c3))
- *(tekton)* Update Tekton Results configuration and network policy for database access ([2a1de10](https://github.com/DragonBishop/data_science_cluster/commit/2a1de10d6734671f160acb9a33cc61863ee82187))
- *(tekton)* Mint new Tekton Results database credentials on every pod start ([8fc597b](https://github.com/DragonBishop/data_science_cluster/commit/8fc597b18442a359486945909d5c21d99aeaad26))
- *(ansible)* Ask for the OpenBao root token up front, only when OpenBao is already initialized ([9eeec41](https://github.com/DragonBishop/data_science_cluster/commit/9eeec4180f51502599a0fe6113db554db8225d67))
- *(ansible)* Verify what terraform/openbao configured after each apply ([fa1f70d](https://github.com/DragonBishop/data_science_cluster/commit/fa1f70dae53c8267f49c8291727d20435af6cb2b))
- *(tekton)* Allow run egress to GitHub and PyPI, set run defaults ([12b705e](https://github.com/DragonBishop/data_science_cluster/commit/12b705eb815d73645ed7f8b233c22e82c5b6b9a0))

### 🐛 Bug Fixes

- *(uninstall)* Leave bpffs mounted and require a reboot before reinstalling ([57f8b1b](https://github.com/DragonBishop/data_science_cluster/commit/57f8b1b8c58f713820361a6e689cc6caf58e4674))
- *(flux)* Apply ESO secrets and Cilium Helm values before their consumers ([abbbc8d](https://github.com/DragonBishop/data_science_cluster/commit/abbbc8d280f7bb264d28510adb1eb3aa82b618dd))
- *(seaweedfs)* Keep master and filer data under SEAWEEDFS_HOST_PATH ([18e23ec](https://github.com/DragonBishop/data_science_cluster/commit/18e23ecd12dc311ba5de37f2042a81931d6a0c64))
- *(cilium)* Audit network policy and add LocalDirectPolicy for bao ([4eb556a](https://github.com/DragonBishop/data_science_cluster/commit/4eb556adc3204220e96759bc03ce5f6bc535fc5d))
- *(just)* Keep the PostgreSQL root certificate under ~/.config/postgresql ([86a968b](https://github.com/DragonBishop/data_science_cluster/commit/86a968b531badf84947ab00785534539ac52dbd2))
- *(ansible)* Prompt for the OpenBao root token when none is available ([e86bf05](https://github.com/DragonBishop/data_science_cluster/commit/e86bf0523be9c01c21871727c984879c8511ceb5))
- *(flux)* Reconcile SeaweedFS before databases so the backup bucket exists first ([8ea7006](https://github.com/DragonBishop/data_science_cluster/commit/8ea7006166260cd8ba8f29b7143ca445b82ea4eb))
- *(ansible)* Stop reporting changes on every bootstrap re-run ([0d348c7](https://github.com/DragonBishop/data_science_cluster/commit/0d348c76d7e4f871fca407ad2736b7c11147b810))
- *(flux)* Deploy the dynamic PostGIS credentials with postgis-cluster ([bae35c9](https://github.com/DragonBishop/data_science_cluster/commit/bae35c9987184bc5227de25bca198dde03a11c2f))
- *(bash)* Read cluster-config values from the ConfigMap kustomize builds ([3c609e7](https://github.com/DragonBishop/data_science_cluster/commit/3c609e7352db018504604dd7f7187dd5bd7fa2a3))
- *(k3s)* Give the bootstrap user write access to the kubeconfig ([52cf7c0](https://github.com/DragonBishop/data_science_cluster/commit/52cf7c0d724de48f3f70dd12482510649c876bf8))
- Update dependencies and versions. ([0c0f5f4](https://github.com/DragonBishop/data_science_cluster/commit/0c0f5f4c3529c620a51d6dccac230a7e2adad013))
  - `plugin-barman-cloud` 0.8.0 → 0.8.1
  - `cloudnative-pg` 0.29.0 → 0.29.1
  - `external-secrets` 2.11.0 → 2.12.0
  - `kubernetes-sigs/gateway-api` v1.6.2 → v1.6.1
  - `k3s-io/k3s` v1.37.0+k3s1 → v1.37.1+k3s1
  - `openbao` 0.30.2 → 0.30.3
  - `seaweedfs` 4.47.0 → 4.48.0
  - `tektoncd/operator` v0.81.1 → v0.81.2
- *(just)* Install Ansible collections before bootstrap ([21285c3](https://github.com/DragonBishop/data_science_cluster/commit/21285c375e70e29bb315d8adbedc8b2ae2f4f76a))
- Update e2e workflow and sync tasks to use FLUX_GIT_BRANCH for dynamic branch handling ([11a659e](https://github.com/DragonBishop/data_science_cluster/commit/11a659ed928bb7932b8e8f2c398a10ae138111e2))

### 📚 Documentation

- Document OpenBao and External Secrets Operator ([106166e](https://github.com/DragonBishop/data_science_cluster/commit/106166e53e411810f2dd276429c8f7436b66c915))
- *(tekton)* Describe the Tekton Results database ([391b35c](https://github.com/DragonBishop/data_science_cluster/commit/391b35c109a64fd6d07c69de2935d069c3df217c))
- Describe the cluster-config patch files, group_vars/all/ and Galaxy collections ([c4a289a](https://github.com/DragonBishop/data_science_cluster/commit/c4a289a399f518690a235a4894c0117bc9aea0b9))
- Bring the README tree and file descriptions up to date ([7e508b2](https://github.com/DragonBishop/data_science_cluster/commit/7e508b2f1f11c47b6815b59f12868e977a4a60c4))
- Move the docs into docs/ and update them for 2.0 ([68eacc0](https://github.com/DragonBishop/data_science_cluster/commit/68eacc0c058ca81959621f6814841c6a73bd7451))

### ♻️ Refactor

- *(cluster-config)* Split the ConfigMap into one patch file per kind of value ([3b347c1](https://github.com/DragonBishop/data_science_cluster/commit/3b347c128aa74fb4aecff8b5bf87b1b1c7272af3))
- *(ansible)* Build cluster_config from the patch files listed in kustomization.yaml ([b7ac561](https://github.com/DragonBishop/data_science_cluster/commit/b7ac5615883968671d4c772e6b658af1c5b30c8f))
- *(ansible)* Split each role's tasks into named task files ([220bc38](https://github.com/DragonBishop/data_science_cluster/commit/220bc38016eb592f9aa42bc77bd486c5ba0eb933))
- *(ansible)* Move the roles into the collection data_science.cluster ([87b1a50](https://github.com/DragonBishop/data_science_cluster/commit/87b1a509ef88c055b81c4a3e427f0b6fe4962265))

### 📦 Dependencies

- *(deps)* Upgrade the Flux controllers to v2.9.6 ([4edd959](https://github.com/DragonBishop/data_science_cluster/commit/4edd959673a6c9f5e37d82720f155690eeadbf4f))
  - `ghcr.io/fluxcd/source-controller` v1.9.4 → v1.9.6
  - `ghcr.io/fluxcd/kustomize-controller` v1.9.4 → v1.9.6
  - `ghcr.io/fluxcd/helm-controller` v1.6.3 → v1.6.5
  - `ghcr.io/fluxcd/notification-controller` v1.9.3 → v1.9.4
  - `fluxcd/flux2` v2.9.4 → v2.9.6

### ⚙️ Miscellaneous Tasks

- *(flux)* Pin flux-system to the openbao branch to test the cluster rollout ([568bca7](https://github.com/DragonBishop/data_science_cluster/commit/568bca71070c355fb98bb91c928944d015f67bd6))
- *(tekton)* Remove Tekton Chains ([8b31012](https://github.com/DragonBishop/data_science_cluster/commit/8b310124499918c9b559318871bb8beab90a67eb))
- *(molecule)* Start Molecule testing of the bootstrap playbook ([1ebaef8](https://github.com/DragonBishop/data_science_cluster/commit/1ebaef8338d19d1eb7607b4168d79c7c382816a7))
- *(tests)* Check cluster-config drift by running flux build and Ansible instead of parsing files ([844b30f](https://github.com/DragonBishop/data_science_cluster/commit/844b30f257d0adee4822de78153b3208fe13edb6))
- *(molecule)* Run role scenarios against one shared podman container ([35106e1](https://github.com/DragonBishop/data_science_cluster/commit/35106e15451c31078ec2d1bbabc6db438c22a1d8))
- *(molecule)* Run the bootstrap playbook as the default scenario ([574eb38](https://github.com/DragonBishop/data_science_cluster/commit/574eb385403960a8b582da781cd19308e5cd334e))
- *(ansible)* Take collections from the ansible package and lint from the project ([5f11162](https://github.com/DragonBishop/data_science_cluster/commit/5f111621a4285bf46e9208d82364054366a25855))
- *(molecule)* Add unit-k3s-config, the first role unit scenario ([e731f90](https://github.com/DragonBishop/data_science_cluster/commit/e731f901b39246223b55ed7d886954265507129f))
- *(molecule)* Add unit-k3s-stale-cilium-dir ([9137592](https://github.com/DragonBishop/data_science_cluster/commit/9137592ea6d8e5dbaa7a8507433d8a15073ebdab))
- *(molecule)* Add unit-openbao-keyfile ([04727f7](https://github.com/DragonBishop/data_science_cluster/commit/04727f77f524d9cd5e8caefa3b8482bc0543d17f))
- *(molecule)* Add unit-openbao-no-passphrase ([9c2e536](https://github.com/DragonBishop/data_science_cluster/commit/9c2e53606fb03d75ed3df73381ec70a3ceca0df8))
- *(molecule)* Add unit-k3s-stale-cilium-interface ([e251958](https://github.com/DragonBishop/data_science_cluster/commit/e2519581210008bc96219437b8d69973eb99e8c5))
- *(molecule)* Add unit-opentofu ([47518c9](https://github.com/DragonBishop/data_science_cluster/commit/47518c90aff52d57a139dbf8c8cc78edf4c9312e))
- Run ansible-lint and the Molecule unit scenarios on pull requests ([179a19a](https://github.com/DragonBishop/data_science_cluster/commit/179a19a54d92641d40a9ea46d4bc4f9ea3e6cec3))
- *(e2e)* Bootstrap a cluster from the integration scenario on pull requests ([afb70e7](https://github.com/DragonBishop/data_science_cluster/commit/afb70e799f08ab412be453e4df2a0360a058c7b4))
- *(release)* Keep the ansible collection version in step with the cluster ([d188922](https://github.com/DragonBishop/data_science_cluster/commit/d188922df08c1ade1a89d5bf2a4b8d4223758807))
- *(devcontainer)* List only installed extensions ([d4083f2](https://github.com/DragonBishop/data_science_cluster/commit/d4083f2673750b1c1767cae17f5afd250c4e369a))

### ◀️ Revert

- *(flux)* Unpin flux-system from the openbao branch ([eed271e](https://github.com/DragonBishop/data_science_cluster/commit/eed271eac713dc08e4ad14e58483b216c6170e33))

## [1.2.0](https://github.com/DragonBishop/data_science_cluster/compare/v1.1.0...v1.2.0) - 2026-10-01

### 🚀 Features

- Add Tekton operator configuration and resource definitions ([a812718](https://github.com/DragonBishop/data_science_cluster/commit/a812718fb9eedcb6a4d6437531d02a61a2385196))
- Update egress rules in CiliumNetworkPolicy for improved FQDN matching ([425347b](https://github.com/DragonBishop/data_science_cluster/commit/425347bde8913823305e67048773289f297d1e53))
- Add TektonConfig with Pipelines, Triggers, and Chains ([1a69d22](https://github.com/DragonBishop/data_science_cluster/commit/1a69d229a5d3c41525580c4a3254004155002c68))
- Sign Tekton Chains artifacts with Vault Transit ([9415b9e](https://github.com/DragonBishop/data_science_cluster/commit/9415b9e3543d2a84145aee861302925d7a4d0876))
- Add tests for Flux-substituted manifests and cluster-config validation ([b4d639c](https://github.com/DragonBishop/data_science_cluster/commit/b4d639c8058006535dd7311e2c48a1818103cd44))

### ♻️ Refactor

- Centralize secret prompts in vars_prompt, allow seaweedfs.github.io egress ([731677e](https://github.com/DragonBishop/data_science_cluster/commit/731677ebf77b33ad400c1ac4ab4bb3e15c1b6c33))
- Move environment-specific values into cluster-config ([224eaf7](https://github.com/DragonBishop/data_science_cluster/commit/224eaf78f8b6378ca568543f8ed50c24d0c4cab7))

### 📦 Dependencies

- *(deps)* Bump cluster resource versions, use GitHub App token for release workflow ([e57a30c](https://github.com/DragonBishop/data_science_cluster/commit/e57a30c9652b22e5687190a55a371e53cab385fd))
  - `k3s-io/k3s` v1.36.4+k3s1 → v1.37.0+k3s1
  - `kubernetes-sigs/gateway-api` v1.6.1 → v1.6.2
  - `cilium` 1.20.1 → 1.20.2
  - `cert-manager` 1.21.1 → 1.21.2
  - `plugin-barman-cloud` 0.7.1 → 0.8.0
  - `seaweedfs` 4.44.0 → 4.47.0
- *(deps)* Update python-copier-template-ds to v1.7.2 ([2175f57](https://github.com/DragonBishop/data_science_cluster/commit/2175f5741a0779c5bff0264ad849440db71a90ef))
  - `python-copier-template-ds` v1.7.0 → v1.7.2

### ⚙️ Miscellaneous Tasks

- Rename package to pgiscluster and prune unused dependencies ([69f2524](https://github.com/DragonBishop/data_science_cluster/commit/69f25244f6907c3ebde367fc681f778e6ec2909d))
- Remove unused modules and update test descriptions ([7d855a8](https://github.com/DragonBishop/data_science_cluster/commit/7d855a8bfcc45279f805712899b9818a1e925551))
- Update project configuration and dependencies for data_science_cluster ([043abbf](https://github.com/DragonBishop/data_science_cluster/commit/043abbf3d53dc7ce4c56609d62f9bc5de3437453))
- Sync project metadata and tooling with copier template ([4026c28](https://github.com/DragonBishop/data_science_cluster/commit/4026c28f8fc0d37b3d11c50be457c3de83a37aa2))
- Adopt copier template v1.7.0 and generate changelog in release PR ([a020913](https://github.com/DragonBishop/data_science_cluster/commit/a02091315e468ce4051f53df478823ce50a26c6d))

## [1.1.0](https://github.com/DragonBishop/data_science_cluster/compare/v1.0.1...v1.1.0) - 2026-09-07

### 🚀 Features

- Add GitHub workflows for linting, testing, and release management ([41c7fd9](https://github.com/DragonBishop/data_science_cluster/commit/41c7fd999c80264d2c1c0447a3aae93350f12344))
- Implement k3s Data Science Cluster provisioning and update Flux tasks for GitHub App integration ([81f23c6](https://github.com/DragonBishop/data_science_cluster/commit/81f23c6c32746f15d7b5fc8fce681ae0dbbadc5d))
- *(uninstall)* Add 'just uninstall' command and script to tear down k3s and clear local state ([b86fcf6](https://github.com/DragonBishop/data_science_cluster/commit/b86fcf687125d177f8b54dd71bd850b13d61a31f))

### 🐛 Bug Fixes

- *(ansible)* Migrate ansible_env to ansible_facts, pause on vault secrets, drop flux wait conditions ([8f52990](https://github.com/DragonBishop/data_science_cluster/commit/8f52990fb5a7ab16d25c4ff9483090eaaf598f21))
- *(ansible)* Update KUBECONFIG default path to use ansible_facts for consistency ([a751cbb](https://github.com/DragonBishop/data_science_cluster/commit/a751cbb5f5039f4c0cb1a1f1c18b207cbc2bc1ec))
- *(bootstrap)* Make one-command cluster bootstrap reliable ([21b9384](https://github.com/DragonBishop/data_science_cluster/commit/21b93845bbcc610bff4d5f139bdf3ea71c0e0877))

### 📚 Documentation

- Update the GitHub authentication instructions, add a GitHub App preflight check ([4373cd0](https://github.com/DragonBishop/data_science_cluster/commit/4373cd0541016422753fee460b150efdfbf908bc))

## [1.0.1](https://github.com/DragonBishop/data_science_cluster/compare/v1.0.0...v1.0.1) - 2026-08-31

### ⚙️ Miscellaneous Tasks

- Use dedicated PAT for release-please instead of repo Actions permission ([661c041](https://github.com/DragonBishop/data_science_cluster/commit/661c041ffbfc393a8e98e1c745d7b3f7820e0b00))

## [1.0.0](https://github.com/DragonBishop/data_science_cluster/compare/v0.6.0...v1.0.0) - 2026-08-31

### 🚀 Features

- Add jsonpatch and kubernetes dependencies and their preflight checks ([5fc34ee](https://github.com/DragonBishop/data_science_cluster/commit/5fc34ee4e16aac436532b80db3c8ad815377e664))
- *(ansible)* Add k3s installation tasks to the k3s role ([9ec9f23](https://github.com/DragonBishop/data_science_cluster/commit/9ec9f23c5b08c9e6ee6abc6f64d9ea1b988498b2))
- Implement firewall setup script for Kubernetes and Cilium ([395ef6f](https://github.com/DragonBishop/data_science_cluster/commit/395ef6f95bc7d33d55ae7ee3b6be04e677f377f2))
- Update firewall configuration and apply Cilium network policies ([f61248f](https://github.com/DragonBishop/data_science_cluster/commit/f61248fc5483bb33b809acb8b1023ace395dad76))
- Add release-please workflow and configuration files ([e636763](https://github.com/DragonBishop/data_science_cluster/commit/e636763ed22e85c960c2ad44cfd7775fc360afe5))

### ⚙️ Miscellaneous Tasks

- *(flux)* Upgrade Flux to v2.9.4 ([9412faf](https://github.com/DragonBishop/data_science_cluster/commit/9412faf294b3c7700b925e490fa8d4ea6543551c))

## [0.6.0](https://github.com/DragonBishop/data_science_cluster/compare/v0.5.0...v0.6.0) - 2026-08-30

### 🚀 Features

- Add bootstrap scripts for cluster and Transit Vault setup ([ad10f19](https://github.com/DragonBishop/data_science_cluster/commit/ad10f19790c0f4eaec7ce8bc565b791bef8088ff))
- Improve firewall and Vault handling in the bootstrap scripts, remove the notebooks ([31bdf9c](https://github.com/DragonBishop/data_science_cluster/commit/31bdf9cb63780e431f98c8b2189aad69c16e2130))
- Improve firewall and Vault handling in the bootstrap scripts ([403a8de](https://github.com/DragonBishop/data_science_cluster/commit/403a8de817f48e76a6905467c6a1d53452622815))
- Add preflight readiness checks for host setup ([ec77447](https://github.com/DragonBishop/data_science_cluster/commit/ec77447e6ebf94dffc10a14160c4cb3eac923bb0))
- Add initial Ansible configuration and playbook for k3s cluster provisioning, update and regroup python dependencies ([1a67084](https://github.com/DragonBishop/data_science_cluster/commit/1a67084523d1a0aa5e52d7281ff850ec55be3222))
- Update Ansible tasks for Vault installation and configuration, including TLS setup and repository adjustments ([ca21885](https://github.com/DragonBishop/data_science_cluster/commit/ca218858e10ba64f88be7c72dd762cbbea8ae446))
- Add Ansible tasks for k3s installation and configuration ([384d3b9](https://github.com/DragonBishop/data_science_cluster/commit/384d3b97a804fb4e11382cc99feb816763c97ab0))
- Update configuration files to use environment variables for resource sizing and versions ([dcea2ea](https://github.com/DragonBishop/data_science_cluster/commit/dcea2ea98607d8bc88293cc1bb560c1c49ab8820))
- Add configuration files for cluster settings and resource sizing, including k3s installation tasks ([4cb0758](https://github.com/DragonBishop/data_science_cluster/commit/4cb075814bd06d85afabb6b1ca315eab7c68b326))
- Update installation instructions and scripts to include envsubst for Cilium configuration ([713d9a5](https://github.com/DragonBishop/data_science_cluster/commit/713d9a583a9ca9604ac9fa028bfe927e4dc52ca0))
- Update Flux role to bootstrap GitHub repository and reconcile vault kustomization ([6fc392b](https://github.com/DragonBishop/data_science_cluster/commit/6fc392b0a241ab3113f5d69cf4f131b2e33cedf9))
- Add Ansible configuration and roles for Vault and k3s integration, including secret management and troubleshooting updates ([c3f5b1f](https://github.com/DragonBishop/data_science_cluster/commit/c3f5b1fc563d378a3fe3365859c98298812bc1ca))
- Update devcontainer and preflight scripts with environment configuration and tooling checks ([a313c64](https://github.com/DragonBishop/data_science_cluster/commit/a313c649ceeccdb26859d4eab6499c669fb5e06c))
- Enhance preflight checks and improve cluster startup scripts for better error handling and pod readiness ([84ae4f1](https://github.com/DragonBishop/data_science_cluster/commit/84ae4f1bac6275bae0bf55e13c18bc630df1e0e1))
- Update Cilium Helm values substitution method and enhance preflight checks; remove deprecated bootstrap script ([a63bac0](https://github.com/DragonBishop/data_science_cluster/commit/a63bac04dfcd33d5c59efb2f946e990d49634867))

### 📚 Documentation

- Refactor setup and troubleshooting guides, fix rumdl config ([0714d2f](https://github.com/DragonBishop/data_science_cluster/commit/0714d2fbe3ae9227302777eae582f878cfee27a2))
- Enhance README for clarity and detail on cluster architecture and components ([542898a](https://github.com/DragonBishop/data_science_cluster/commit/542898a0db1f5a467795606a67ad69d7ddc6eddd))

### ♻️ Refactor

- Give cluster-config its own Flux Kustomization and update the install scripts ([c118871](https://github.com/DragonBishop/data_science_cluster/commit/c118871c9be880bc25a63e266919204061ba87b6))
- *(vault)* Consolidate Vault deployment and initialization into the bootstrap ([11e5f86](https://github.com/DragonBishop/data_science_cluster/commit/11e5f861c5a01edb7d12a2996c135fec73b06e07))
- Clean up comments and improve variable descriptions in Terraform configurations ([a0545f5](https://github.com/DragonBishop/data_science_cluster/commit/a0545f5d13f281f6edc25bd4e6682b4d154c88be))
- Rework the start and stop cluster scripts for k3s management and backups ([8a9c75d](https://github.com/DragonBishop/data_science_cluster/commit/8a9c75dfd490bd5d9b073092d6fd759f7329e34b))
- Improve error handling and process management in the start and stop cluster scripts ([374d2c5](https://github.com/DragonBishop/data_science_cluster/commit/374d2c5bd6a74b9bb80ec6a0caa3c4bd6bbc8693))

### 📦 Dependencies

- *(deps)* Bump PostGIS, SeaweedFS, Flux, Vault, VSO, Cilium and Terraform provider versions ([eb8f938](https://github.com/DragonBishop/data_science_cluster/commit/eb8f9381fa979ad16730b52db01ca2aa26b138b4))
  - `python` 3.14-slim → 3.14.7-slim
  - `actions/checkout` v6 → v7.0.1
  - `astral-sh/setup-uv` v7 → v10.0.1
  - `actions/setup-python` v6 → v7.0.0
  - `MishaKav/pytest-coverage-comment` main → v1.11.2
  - `ghcr.io/cloudnative-pg/postgis` 18.3-3.6.2-system-trixie → 18.6-3.6.4-system-trixie
  - `ghcr.io/fluxcd/source-controller` v1.9.3 → v1.9.4
  - `ghcr.io/fluxcd/notification-controller` v1.9.2 → v1.9.3
  - `dbt-core` >=1.12.0 → >=1.12.3
  - `dlt` >=1.29.1 → >=1.30.0
  - `ipykernel` >=6.29.5 → >=7.3.0
  - `plotly` >=6.9.0 → >=7.0.0
  - `prefect` >=3.8.1 → >=3.8.4
  - `sqlalchemy` >=2.0.51 → >=2.0.52
  - `pytest` >=8 → >=9.1.1
  - `pytest-cov` >=7.0.0 → >=7.1.0
  - `nbwipers` >=0.6.1 → >=0.7.1
  - `prek` >=0.3.6 → >=0.4.14
  - `ruff` >=0.13.0 → >=0.16.4
  - `hashicorp/kubernetes` ~> 2.31 → ~> 3.2
  - `hashicorp/vault` ~> 5.0 → ~> 5.11
  - `hashicorp/local` ~> 2.5 → ~> 2.9
  - `dbt-core` 1.12.2 → 1.12.3
  - `plotly` 6.9.0 → 7.0.0
  - `prefect` 3.8.3 → 3.8.4
  - `python` 3.14.4 → 3.14.7
  - `seaweedfs` 4.40.0 → 4.44.0
  - `vault-secrets-operator` 1.5.0 → 1.5.1
  - `vault` 0.34.0 → 0.34.1
  - `hashicorp/vault` 2.0.3 → 2.0.4
  - `cilium` 1.20.0 → 1.20.1
  - `fluxcd/flux2` v2.9.3 → v2.9.4

### ⚙️ Miscellaneous Tasks

- Add cluster naming support and reorganize install docs ([c34ea69](https://github.com/DragonBishop/data_science_cluster/commit/c34ea699528911bfc1d6d517bf0c9af5e99049d3))
- Restructure devcontainer setup with new host and cluster configurations ([9d1e250](https://github.com/DragonBishop/data_science_cluster/commit/9d1e250b9507c51c28412f3b4b4f7e36eca79d1b))
- *(dev)* Reorder justfile recipes, add prek hook setup, and sync dependencies ([5561acd](https://github.com/DragonBishop/data_science_cluster/commit/5561acd3491668cb2b76a1067135b50abd289e75))
- Ignore rumdl cache and virtualenv directory variants in gitignore ([c9e8a5e](https://github.com/DragonBishop/data_science_cluster/commit/c9e8a5e55d82a5c5afd54d5e59fc828f945e8a3b))
- Remove notebooks and jupyter tooling to match include_notebooks=false ([c191cb1](https://github.com/DragonBishop/data_science_cluster/commit/c191cb1ba721be52cd14b3d9d9265ccc483ac62c))

## [0.5.0](https://github.com/DragonBishop/data_science_cluster/compare/v0.4.0...v0.5.0) - 2026-08-21

### 🚀 Features

- Add postgis CiliumNetworkPolicy ([2e47617](https://github.com/DragonBishop/data_science_cluster/commit/2e47617bf6ccd941ce34ec8062d88c4b367deb37))
- Add vault CiliumNetworkPolicy ([660b09b](https://github.com/DragonBishop/data_science_cluster/commit/660b09b991881eadf8aa2728e2ea69a198dc81bc))
- Add vault-secrets-operator CiliumNetworkPolicy ([24e3784](https://github.com/DragonBishop/data_science_cluster/commit/24e3784fa8282d3bf7caf4cf6a0954f57b50269f))
- Add cnpg-operator CiliumNetworkPolicy ([055b44b](https://github.com/DragonBishop/data_science_cluster/commit/055b44b6f0996ccd53080c3e0f5a4032c97d831f))
- Add clusterwide CiliumNetworkPolicy, rename flux-system allow-kubelet-probes to flux-networkpolicy ([b05880e](https://github.com/DragonBishop/data_science_cluster/commit/b05880e118213031fabae1d54221f2a0ec632f0d))
- Add Vault 2-tier PKI engine (root/intermediate CA, internal-server role) ([dbab245](https://github.com/DragonBishop/data_science_cluster/commit/dbab24592c84fa2eb10f2d27bebf6d3f53190978))
- Add/extend CiliumNetworkPolicies for cert-manager, cnpg-operator, vault ([52213a3](https://github.com/DragonBishop/data_science_cluster/commit/52213a324a76e7577104d1d4820cc00356969f05))
- Add CNPG-managed localhost Service for postgis-cluster ([7839f33](https://github.com/DragonBishop/data_science_cluster/commit/7839f332de7c9367f9eb56d6a86ee0b685904273))
- Enable Cilium localRedirectPolicy for node-local Service redirection ([0801f26](https://github.com/DragonBishop/data_science_cluster/commit/0801f26f0b8c41e463bcf5e09343ce4c020e90da))
- Expose postgis-cluster primary on localhost:5432 ([e03f28f](https://github.com/DragonBishop/data_science_cluster/commit/e03f28f98f3901bbbc28d78d53499bd884cb9107))
- Add db-connect, vault-pf, and thin start/stop wrappers to justfile ([d900a7d](https://github.com/DragonBishop/data_science_cluster/commit/d900a7ddf637319860c00c717708087a3c634593))
- Add just status, a read-only cluster health check ([8480f2a](https://github.com/DragonBishop/data_science_cluster/commit/8480f2a33b241de317fd2776af711cc84af765fa))
- Add bootstrap recipes for k3s config, cluster network, Cilium, and Vault setup ([82e55cc](https://github.com/DragonBishop/data_science_cluster/commit/82e55cc0ebd7d2bec25df74bd3898fb2f332daf0))

### 🐛 Bug Fixes

- Grant NetworkPolicy baseline egress for apiserver, cluster, CoreDNS upstream ([934aee5](https://github.com/DragonBishop/data_science_cluster/commit/934aee5f6eefdfa018366060ebfac5de41fb68f3))
- S3/Barman TLS via Vault PKI (endpointCA, seaweedfs-s3-tls, HTTPS probes) ([61471ac](https://github.com/DragonBishop/data_science_cluster/commit/61471ac01cbcaf6452c1ac48b1ccf8215debfc3a))
- Flux Kustomization dependsOn wiring for vault/cert-manager rollout ([db96bb2](https://github.com/DragonBishop/data_science_cluster/commit/db96bb2d4d311660dad743009537386a4d1d4d03))
- Allow world-entity ingress to postgis on 5432 ([ba5a0e6](https://github.com/DragonBishop/data_science_cluster/commit/ba5a0e6f1825dd49d9549dbd15fbc10b3c6b7719))
- Hubble.internal TLS verification (wrong SAN, wrong CA) ([1961bcb](https://github.com/DragonBishop/data_science_cluster/commit/1961bcb936df849a4faeed039554092474986d83))

### 📚 Documentation

- Update README/INSTALLATION for NetworkPolicy and secrets refactor ([2e4a262](https://github.com/DragonBishop/data_science_cluster/commit/2e4a262c3ad9751233aea0135553d11e48c19822))
- Update INSTALLATION, README, and troubleshooting for Vault PKI rollout ([f9803f9](https://github.com/DragonBishop/data_science_cluster/commit/f9803f9fd48a23374e728ee17847cb63b8fdd627))
- Document postgis-localhost.yaml and localRedirectPolicy ([a333a0c](https://github.com/DragonBishop/data_science_cluster/commit/a333a0cccf9f23b87347e39da2b9c204f9a3dcbe))
- Reference new justfile recipes in INSTALLATION.md and README.md ([58b99b9](https://github.com/DragonBishop/data_science_cluster/commit/58b99b94fbac2ed43b775fa73380ec471e00f514))
- Reference new bootstrap recipes, reorganize Cluster Operations table ([9947d0e](https://github.com/DragonBishop/data_science_cluster/commit/9947d0ed96120e677e132d4828175990e2974a4d))
- Reorganize install steps into 7a/7b, add table of contents ([9cdc460](https://github.com/DragonBishop/data_science_cluster/commit/9cdc4601d11c590c13409f656827c95a0cf6fcf3))

### ♻️ Refactor

- Move cluster-config from Kubernetes ConfigMap to Terraform-managed secret ([16c4205](https://github.com/DragonBishop/data_science_cluster/commit/16c4205bbf5082e9e7384ace1f18c6882722a4a9))
- Consolidate vault-bootstrap and vault-database terraform into terraform/vault ([cf1d783](https://github.com/DragonBishop/data_science_cluster/commit/cf1d7831e0d875602e5d3dda2f39224f29f2aebe))
- Consolidate gateway and hubble TLS issuance onto vault-pki-issuer ([4d25ce8](https://github.com/DragonBishop/data_science_cluster/commit/4d25ce848bb52e0395e66d78f70e082526b3ca34))

### ⚙️ Miscellaneous Tasks

- Prune unused packages from uv.lock ([2f3cc09](https://github.com/DragonBishop/data_science_cluster/commit/2f3cc09b218e62904a05a13b3c3d426dd05251a0))
- Trim comments in Kubernetes manifests and devcontainer config ([48d6a31](https://github.com/DragonBishop/data_science_cluster/commit/48d6a316ce914334d216b718bad717afedbbe004))
- Trim comments in cluster scripts ([18abb76](https://github.com/DragonBishop/data_science_cluster/commit/18abb76e42e4dec9395352dbd6938ad6156d4ee1))
- Remove unused postgres-proxy deployment from postgis-cluster.yaml ([67eb503](https://github.com/DragonBishop/data_science_cluster/commit/67eb5033400d7caeabc7e16b72bc2bf8c02e76cd))
- Refresh uv.lock ([069e18a](https://github.com/DragonBishop/data_science_cluster/commit/069e18a479de750ae4fd8c28e6d5c1ed96db1004))

### ◀️ Revert

- Drop loopback externalIPs Service (rejected by Kubernetes API) ([ad2db0a](https://github.com/DragonBishop/data_science_cluster/commit/ad2db0a9b1a7aff757fe5f7c2438bda0024ee91d))

## [0.4.0](https://github.com/DragonBishop/data_science_cluster/compare/v0.3.0...v0.4.0) - 2026-08-13

### 🚀 Features

- Add kustomize configuration files for Cilium and Vault; update vault-values.yaml for environment variable handling ([5be7723](https://github.com/DragonBishop/data_science_cluster/commit/5be7723c4b2c6dc1f5a2dee84db50af925293620))
- Add cluster-config.yaml single source of truth, wire manifests via Flux postBuild substitution ([faf333d](https://github.com/DragonBishop/data_science_cluster/commit/faf333dd5f10db25580210f3432aa5d06382696a))
- Add Terraform vault-transit-bootstrap module ([b8643c1](https://github.com/DragonBishop/data_science_cluster/commit/b8643c1caa93b11742c18dea8f00a67de5260e5c))
- Enhance resource management across components, add Cilium NetworkPolicies for health checks ([41fb1f9](https://github.com/DragonBishop/data_science_cluster/commit/41fb1f93a7f5114fa167108503ed80157913f8c1))
- Update retention policy for backups to 4 days and enhance Cilium network policies for SeaweedFS ([e62366c](https://github.com/DragonBishop/data_science_cluster/commit/e62366c6760b4690fa4293592ce4cca4213a30cc))

### 📚 Documentation

- Remove ROADMAP.md, shift to GitHub Issues for planning and tracking ([bea44dd](https://github.com/DragonBishop/data_science_cluster/commit/bea44dd050de89df54fd97ab50fd77b0c6f17e04))
- Update installation and troubleshooting guides; enhance clarity and modularity of cluster services ([4bf442a](https://github.com/DragonBishop/data_science_cluster/commit/4bf442af8d9c5e6c3e4cb0b3b1c323f99c237987))
- Update troubleshooting and installation docs for DNS/cert changes ([0e6a5a4](https://github.com/DragonBishop/data_science_cluster/commit/0e6a5a4204d98d0b2ee61131af8eb6a9ec0b0dbf))
- Update installation and troubleshooting documentation; clarify steps for k3s reinstallation and Vault setup ([f585bd2](https://github.com/DragonBishop/data_science_cluster/commit/f585bd2ca241cde99b3afb340d5c4eb4c540f43b))
- Update justfile description for clarity on setup commands ([de9f554](https://github.com/DragonBishop/data_science_cluster/commit/de9f554c0947808b196170db9f4ab1611fc5a0f0))
- Update troubleshooting docs for kubeconfig and cluster shutdown changes ([b760b22](https://github.com/DragonBishop/data_science_cluster/commit/b760b22654db3822d65b5902a87796335d35dde1))
- Update component descriptions and organization in README.md for clarity ([65522c4](https://github.com/DragonBishop/data_science_cluster/commit/65522c46dc53980e9b5eb9ab981903b10a6e69f5))
- Update installation instructions and README for clarity; refine Terraform configurations and comments ([97d973a](https://github.com/DragonBishop/data_science_cluster/commit/97d973ad8eac1d076f7775175644dccfb8fad8f1))

### ♻️ Refactor

- Replace infrastructure/dns with coredns-custom internal DNS zone ([a9287f3](https://github.com/DragonBishop/data_science_cluster/commit/a9287f3bbd514ea69dbc9e5a226b982722fbe3a3))
- Consolidate DNS/gateway L2-LB policies into single LAN policy, enable gatewayAPI/egressGateway ([da6c30e](https://github.com/DragonBishop/data_science_cluster/commit/da6c30eb5eab28a1f6e6b7310f687fc9e8bba16b))
- Clarify comments in postgis, gateway, hubble, namespace manifests ([ba8d56a](https://github.com/DragonBishop/data_science_cluster/commit/ba8d56a224626abec830542bb7d1cfbd5e5afcfc))
- Update TLS configurations and enhance Vault integration across cluster services ([eaeb0c0](https://github.com/DragonBishop/data_science_cluster/commit/eaeb0c0fec3669d158f7e97b39e5f8ff5dc3a094))
- Remove sync-kubeconfig.sh, kubeconfig now managed directly by k3s ([b124471](https://github.com/DragonBishop/data_science_cluster/commit/b12447105ff3455c03414bbc8172085eed4cc46e))

### ⚙️ Miscellaneous Tasks

- Add ML orchestration dependencies ([2551e58](https://github.com/DragonBishop/data_science_cluster/commit/2551e58959be9962fb6f3459e9c1b5a152d62c5e))

## [0.3.0](https://github.com/DragonBishop/data_science_cluster/compare/v0.2.0...v0.3.0) - 2026-08-05

### 🚀 Features

- *(flux)* Add Flux v2.9.3 component manifests ([ad789f1](https://github.com/DragonBishop/data_science_cluster/commit/ad789f12cd0446a7c6b1d1152ec46f0a0db4490f))
- *(flux)* Add Flux sync manifests ([bd9383c](https://github.com/DragonBishop/data_science_cluster/commit/bd9383c486659499395afe5c484b1f9c05b63d38))
- Add Gateway API CRDs Flux Kustomization ([086dc21](https://github.com/DragonBishop/data_science_cluster/commit/086dc21d827d5954278ea4615282badd47ff3f2b))
- Add namespaces Flux Kustomization ([42c99d1](https://github.com/DragonBishop/data_science_cluster/commit/42c99d151773316927245769b9f0c702a37b64a1))
- Add cert-manager Flux Kustomization ([df9324b](https://github.com/DragonBishop/data_science_cluster/commit/df9324b4acef5259f0d7801beb3e8e6b8465b4c2))
- Update seaweedfs backups manifest and cluster scripts for Flux migration ([3f9dedd](https://github.com/DragonBishop/data_science_cluster/commit/3f9dedd4462f8d6b1afc08bcbb324555e9f76b6c))
- Add Cilium Flux Kustomization and HelmRelease ([8f3ee50](https://github.com/DragonBishop/data_science_cluster/commit/8f3ee50db901ede6a9ddea16cc8fed4a9ad92ab9))
- Replace vendored cert-manager CRD dump with Helm-based HelmRelease ([960779e](https://github.com/DragonBishop/data_science_cluster/commit/960779e724907a829c97eea4d704b7ff1371474c))
- Add cert-manager namespace to infrastructure configuration ([f9491b7](https://github.com/DragonBishop/data_science_cluster/commit/f9491b712f983e11612fa9a1b03e163bd2646e2f))
- Add Vault Flux Kustomization and HelmRelease ([86f7afd](https://github.com/DragonBishop/data_science_cluster/commit/86f7afd44aa595014be9ed4bf6aaa88e9729a876))
- Add Terraform vault-bootstrap module (auth, kv, encryption) ([d5f5072](https://github.com/DragonBishop/data_science_cluster/commit/d5f50722a2062c0ec6f53a4c794586daedaa11aa))
- Add CNPG operator and Vault Secrets Operator Flux Kustomizations and HelmReleases ([1ee70d8](https://github.com/DragonBishop/data_science_cluster/commit/1ee70d8db09056ebacded0792bf7477e3e5401b9))
- Add Barman Cloud Flux Kustomization and HelmRelease ([8fea3d5](https://github.com/DragonBishop/data_science_cluster/commit/8fea3d5529da29d6e7a6d12496f6077c31f9db86))
- Add SeaweedFS Flux Kustomization and HelmRelease ([da16281](https://github.com/DragonBishop/data_science_cluster/commit/da162810f06987f55536fe5c564c5037aea0ab67))
- Add postgis-database Database CRD, simplify postgis-cluster.yaml Kustomization ([b85def1](https://github.com/DragonBishop/data_science_cluster/commit/b85def1f0d6366b07d8e79a4665619b02dac585c))
- Add SeaweedFS NetworkPolicy restricting master/filer to databases namespace ([ed78c41](https://github.com/DragonBishop/data_science_cluster/commit/ed78c411966fb9bb6f66dfb19ac3e9937a311e33))
- Add Terraform vault-database module ([c086aa3](https://github.com/DragonBishop/data_science_cluster/commit/c086aa38f15d48ec1ad5ae2184bf69c7bb976da8))
- Add external LoadBalancer service for postgis, Cilium L2 announcement policy and LB IP pool ([4b41c67](https://github.com/DragonBishop/data_science_cluster/commit/4b41c67b17a449450f2ded0f0abd26dc1ea24b1f))
- Add shared Gateway component with dedicated Cilium L2/LB policies ([544dbfd](https://github.com/DragonBishop/data_science_cluster/commit/544dbfd4727ba9e531d6957d63f70ef71657ed86))
- Add dedicated DNS component with Cilium L2/LB policies ([d04948c](https://github.com/DragonBishop/data_science_cluster/commit/d04948ccc51959908bd0acbae2d066a3d3427db8))
- Add dedicated Hubble component ([7b92ff9](https://github.com/DragonBishop/data_science_cluster/commit/7b92ff951b9909907a894c3beb2987f822b636de))
- Add Hubble Relay/UI configuration, integrate with Cilium HelmRelease ([5f27692](https://github.com/DragonBishop/data_science_cluster/commit/5f27692cc78d88de4b836305706797aa366d72b5))
- Add Hubble Relay configuration and troubleshooting guidance for firewall settings ([0603a8f](https://github.com/DragonBishop/data_science_cluster/commit/0603a8fdd0c84cf50b0ec81b339e3162b3b32eaa))
- Add the Vault CLI to the devcontainer and justfile ([96957ee](https://github.com/DragonBishop/data_science_cluster/commit/96957ee88686a74add6823851cdf0f6d0737a577))

### 🐛 Bug Fixes

- Add schemas to postgis-database.yaml Database CRD ([feb31ce](https://github.com/DragonBishop/data_science_cluster/commit/feb31ce3e43551e6817fdcae6b49db06afe9fa10))
- Hubble health check in Cilium release ([e180166](https://github.com/DragonBishop/data_science_cluster/commit/e1801667a75982f57bc3509ed6fef3dc50c0e1ab))
- Enable BPF masquerade in Cilium to prevent pod-to-host timeouts ([b8be929](https://github.com/DragonBishop/data_science_cluster/commit/b8be929bdec4d9cb1b4f7a1c4acd73c9a68b5c53))

### 📚 Documentation

- Split docs into README/INSTALLATION/troubleshooting ([9f0403f](https://github.com/DragonBishop/data_science_cluster/commit/9f0403ff0623aead9631bfc279021b8ba0791511))
- Add README table of contents, rename devcontainers/ to .devcontainer/ ([8d7b471](https://github.com/DragonBishop/data_science_cluster/commit/8d7b471eff3d720ab599c13fa38803fd4625def0))

### ♻️ Refactor

- *(flux)* Move Cilium values into infrastructure/cilium/ ([8adad57](https://github.com/DragonBishop/data_science_cluster/commit/8adad57c677c80c83ba23b175d9efebc175d1629))
- *(flux)* Move Vault values into infrastructure/vault/, drop the old NetworkPolicy manifest ([ba80f6b](https://github.com/DragonBishop/data_science_cluster/commit/ba80f6bd19c13e5f5a0c7333ce14beb96d149b61))
- *(flux)* Move postgis-cluster, postgres-tls and vso-setup into apps/databases/ ([8af2a2c](https://github.com/DragonBishop/data_science_cluster/commit/8af2a2c73410d9d3a1d3a0128322e59617347632))
- Simplify operator availability check in stop-cluster.sh ([e56ffb0](https://github.com/DragonBishop/data_science_cluster/commit/e56ffb047cc70ecd2862745ee0861d41b4543a13))
- Replace postgis-external-service with postgis-tcproute ([923c196](https://github.com/DragonBishop/data_science_cluster/commit/923c196dfeb421385628d7b39a6caf50c8133619))
- Move cluster scripts to src/bash/ ([a309e1a](https://github.com/DragonBishop/data_science_cluster/commit/a309e1a6bdd9e45c72183b8c612d9b67295e02d8))
- Clean up justfile, drop unnecessary settings file, use dynamic Cilium versioning ([3dab44a](https://github.com/DragonBishop/data_science_cluster/commit/3dab44a3e230e6462fa4cbdc719267194dc49ad5))

### ⚙️ Miscellaneous Tasks

- Convert GitHub issue templates from Markdown to YAML forms ([8704e75](https://github.com/DragonBishop/data_science_cluster/commit/8704e756d4a632e15e8efc5805bade3bb4cff276))
- Remove old Markdown issue templates, superseded by YAML forms ([846dc27](https://github.com/DragonBishop/data_science_cluster/commit/846dc27ad5666bd604ad72dcc6b3013abdcca7fc))
- Remove .archive/, legacy pre-Flux manifests no longer needed ([a1ecbae](https://github.com/DragonBishop/data_science_cluster/commit/a1ecbae38ce87cd2618ea945dd6a4c96338559da))
- Initialize the project from the copier template ([1e054a6](https://github.com/DragonBishop/data_science_cluster/commit/1e054a634c4ded7ae38dd9cc3bf7c4e19fe7c158))
- Add ETL/ML Python dependencies, remove placeholder report stubs ([b99fe27](https://github.com/DragonBishop/data_science_cluster/commit/b99fe27f2f5bfb23118dbdd663a5cd5cf74db104))
- Remove personal contact links from issue template config ([6d10183](https://github.com/DragonBishop/data_science_cluster/commit/6d101832713ad36fe26da9c80511964c39b5fe82))
- Sync copier template to v1.0.4 ([c686226](https://github.com/DragonBishop/data_science_cluster/commit/c68622625962735a873901562e779342946ef36a))

## [0.2.0](https://github.com/DragonBishop/data_science_cluster/compare/v0.1.0...v0.2.0) - 2026-08-02

### 🚀 Features

- Switch postgis-cluster to dynamic Vault secrets, add Barman/SeaweedFS backups ([113957d](https://github.com/DragonBishop/data_science_cluster/commit/113957d0d4dcd1dd2f4d09610c30cef4fc62c9e6))
- Add SeaweedFS backup restoration and pre-flight validation to README ([fdd5de5](https://github.com/DragonBishop/data_science_cluster/commit/fdd5de50a808c0d0e4d201f2b6dc8153cd20aefd))
- Add Cilium configuration ([41e9bcb](https://github.com/DragonBishop/data_science_cluster/commit/41e9bcb77474076e7fee2bdb9ab2dc253ba019f3))
- Enhance cluster startup/shutdown scripts ([621d6de](https://github.com/DragonBishop/data_science_cluster/commit/621d6de0fcd4b0a5b698ec44fc351fd95b9ad056))

### 🐛 Bug Fixes

- Restore trimmed devcontainer.json content ([2a1534b](https://github.com/DragonBishop/data_science_cluster/commit/2a1534b8f9ffc9fd73bafeced860c1eae2a57292))
- Correct bug report issue form title/name fields ([679049b](https://github.com/DragonBishop/data_science_cluster/commit/679049b61d3119c6870b578b7dd33a0970b47ced))
- Remove GitHub bug report YAML form (schema issue), consolidate gitignore into .gitignore ([1d1a4e8](https://github.com/DragonBishop/data_science_cluster/commit/1d1a4e8c5bea513644b293b839a98090db4f2f8f))

### 📚 Documentation

- Update README with project roadmap, refine devcontainer and cluster scripts ([4c1eded](https://github.com/DragonBishop/data_science_cluster/commit/4c1ededba40d69592c6d42d62808445ef0ccd04e))
- Update README and ROADMAP for clarity in Vault and k3s configurations ([1ea173d](https://github.com/DragonBishop/data_science_cluster/commit/1ea173d28ebfc69488adbb77702282bc5f2aa880))
- Clarify systemd-to-script handover in README and cluster scripts ([4675294](https://github.com/DragonBishop/data_science_cluster/commit/4675294318570f6913c82e59e47d03a0e1faf398))
- Add SeaweedFS backup restore instructions, pre-flight validation, backup gitignore patterns ([27df2c2](https://github.com/DragonBishop/data_science_cluster/commit/27df2c25b59abf5c43dce4225e5fc98b07dff9c4))
- Add first-time setup instructions, optional Headlamp installation ([06440a2](https://github.com/DragonBishop/data_science_cluster/commit/06440a2c04e08242a0e1ee5c7c1151e04676b8dd))

### ⚙️ Miscellaneous Tasks

- Rename k3s_archive/.vscode/tasks.json to .archive/, simplify devcontainer Dockerfile ([8644e93](https://github.com/DragonBishop/data_science_cluster/commit/8644e93c4e42c72d7cd8b70880435a8410ccaff6))
- Archive superseded MinIO backups manifest ([aba2a6f](https://github.com/DragonBishop/data_science_cluster/commit/aba2a6f9c0977622f736d5a14d62000e5798b16b))
- Add GitHub issue form templates ([2bad7ae](https://github.com/DragonBishop/data_science_cluster/commit/2bad7ae5e58df25cdb287cc60911996a36e36c10))
- Remove misplaced issue templates from .vscode/ ([d4b736b](https://github.com/DragonBishop/data_science_cluster/commit/d4b736b32841e3e605ecfd0e740d6a8c945c5977))
- Add a GitHub bug report issue form ([6fc578d](https://github.com/DragonBishop/data_science_cluster/commit/6fc578dbe98c40944e5f7881fa6ccceab116b776))
- Add GitHub issue templates in Markdown format ([74d92f7](https://github.com/DragonBishop/data_science_cluster/commit/74d92f7122df6ee9a18685062178e7ac92110a25))

## [0.1.0](https://github.com/DragonBishop/data_science_cluster/releases/tag/v0.1.0) - 2026-07-24

### 🚀 Features

- Create the repository with the PostgreSQL/PostGIS stack and setup README ([c8d0be0](https://github.com/DragonBishop/data_science_cluster/commit/c8d0be0c3d52a8be7ca65ed743206a0ace8e961d))
- Add Falco runtime security scanning, initialize uv python project ([de9b003](https://github.com/DragonBishop/data_science_cluster/commit/de9b00359c3c58b8e0a66fb46c7f9a61f5e23cd8))
- Add CNPG postgis-cluster manifest, add MinIO backups manifest, retire postgis-k3s.yaml ([6b81045](https://github.com/DragonBishop/data_science_cluster/commit/6b81045a5d769d0e1074bd56f290f2e272b3a9c9))
- Add transit-vault secrets (vault-values, vso_setup), retire vault-manifest.yaml ([681921c](https://github.com/DragonBishop/data_science_cluster/commit/681921ce29a438b6f642d74f6134169bc42effd6))
- Add start-cluster.sh, stop-cluster.sh, sync-kubeconfig.sh scripts ([4e09d13](https://github.com/DragonBishop/data_science_cluster/commit/4e09d13a23352d37667a51b96f5ffff8e08ed605))
- Improve start-cluster.sh error handling and reporting ([5335472](https://github.com/DragonBishop/data_science_cluster/commit/533547275691a905abfd11b185da813cb21aa088))
- Add CiliumNetworkPolicy for Vault ingress, dynamic host IP support ([1773e2d](https://github.com/DragonBishop/data_science_cluster/commit/1773e2d2fc673b4208bcf5a33ae929ab0f1681ff))
- Add VS Code task for Headlamp startup, update README/ROADMAP ([dc3ec5e](https://github.com/DragonBishop/data_science_cluster/commit/dc3ec5ee5094a3a13693773f9e8717566ec9e081))
- Add devcontainer Dockerfile and devcontainer.json, rename README_cluster.md to README.md ([c7340dd](https://github.com/DragonBishop/data_science_cluster/commit/c7340dd66574540bf9d3fb152a64225da6e5de6f))

### 🐛 Bug Fixes

- Insert env vars in vault-values.yaml, remove WSL-side extra copy in sync-kubeconfig.sh ([122d20c](https://github.com/DragonBishop/data_science_cluster/commit/122d20cac194159e4a8d956fc19d2379226de9af))

### 📚 Documentation

- Document kubeconfig sync workflow for Headlamp/Lens/VS Code access ([bcfa6f0](https://github.com/DragonBishop/data_science_cluster/commit/bcfa6f00a51b518f263bd80171a80a9c5dc76f4e))
- Rewrite README for CNPG/vault/script changes, add pipeline planning doc, remove main.py stub ([f7e6169](https://github.com/DragonBishop/data_science_cluster/commit/f7e6169183220f36041d37a94e1876045867d021))
- Add ROADMAP.md, remove pipeline.md, update README for new layout ([5e460c4](https://github.com/DragonBishop/data_science_cluster/commit/5e460c43cd4475bb636655f19f562ded4dd46259))
- Clarify Cilium installation prerequisites and commands ([1060fa9](https://github.com/DragonBishop/data_science_cluster/commit/1060fa9782cefc309c33b9caefa854ac13370c73))
- Expand ROADMAP foundational/ETL/ML sections, add notes on alternatives ([42d6054](https://github.com/DragonBishop/data_science_cluster/commit/42d6054eba47ea3d12135c6b9baaa50622a75181))

### ♻️ Refactor

- Reorganize into manifests/ and scripts/ directories, expand start/stop-cluster.sh and postgis-cluster.yaml ([d33c6b9](https://github.com/DragonBishop/data_science_cluster/commit/d33c6b9b9a7777576997775089cdb2a014517885))
- Improve sync-kubeconfig.sh clarity and validation checks ([fa816f5](https://github.com/DragonBishop/data_science_cluster/commit/fa816f5774fd2b99b28f647c85e103010812f2fb))
- Simplify sync-kubeconfig.sh, deploy Headlamp in-cluster instead of Windows client ([4261f80](https://github.com/DragonBishop/data_science_cluster/commit/4261f80a105f07932a491c98601cd694f4104d06))

### ⚙️ Miscellaneous Tasks

- Rename vso_setup.yaml to vso-setup.yaml ([1e6a214](https://github.com/DragonBishop/data_science_cluster/commit/1e6a214fc09a57aa31dbb67173cafdc9cdc8e35c))
- Add .gitignore ([0b3797b](https://github.com/DragonBishop/data_science_cluster/commit/0b3797bd8e88879ebf890adf701cf5e8b2f4fb9d))
- Archive legacy k3s manifests into k3s_archive/ ([65c9cca](https://github.com/DragonBishop/data_science_cluster/commit/65c9cca9a4881539ee52842023a778336834b74b))

<!-- generated by git-cliff -->
