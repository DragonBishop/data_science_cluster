## [3.5.1](https://github.com/DragonBishop/data_science_cluster/compare/v3.5.0...v3.5.1) - 2026-12-07

### 📚 Documentation

- Update the pytest descriptions ([b002021](https://github.com/DragonBishop/data_science_cluster/commit/b0020212ed7c359bc44b11b1ada71a2fea4e7982))

### 🧪 Testing

- Expand network policy and OpenBao credential tests ([d0ef2a0](https://github.com/DragonBishop/data_science_cluster/commit/d0ef2a0a4c81220c5437ab0696906aa7ac9bd522))

## [3.5.0](https://github.com/DragonBishop/data_science_cluster/compare/v3.4.0...v3.5.0) - 2026-12-07

### 🚀 Features

- *(tekton)* Run pipelines through Kubernetes API ([0ec59ff](https://github.com/DragonBishop/data_science_cluster/commit/0ec59ff154247d68b52a058dcb824ce493734512))
- *(database)* Create verified dump archives ([062f225](https://github.com/DragonBishop/data_science_cluster/commit/062f2255ddc243ae27f747f1bd489bbb836790dc))
- *(just)* Standardize cluster command interface ([9552b98](https://github.com/DragonBishop/data_science_cluster/commit/9552b984dc06a3adf9623c95737b283ee3c187a5))
- *(devcontainer)* Add Just editor and build tools ([a7819d0](https://github.com/DragonBishop/data_science_cluster/commit/a7819d05b3ed9056f25e0bb2c4b4a1a54b95d155))

### 🐛 Bug Fixes

- *(k3s)* Preserve workstation kubeconfig metadata ([1c50538](https://github.com/DragonBishop/data_science_cluster/commit/1c5053850c8325b9011368ca73d2d908a1506fc9))
- *(shellcheck)* Avoid grep pipelines under pipefail ([37abd74](https://github.com/DragonBishop/data_science_cluster/commit/37abd7413e7333ab956c55a90f8375bc7e0f136e))

### 📚 Documentation

- *(api)* Center cluster guides on API reference ([d00bc29](https://github.com/DragonBishop/data_science_cluster/commit/d00bc299ec08f4416f1b7564d73bbae119ccba2d))

### 🧪 Testing

- *(ansible)* Add cluster playbook syntax check ([16ac5c2](https://github.com/DragonBishop/data_science_cluster/commit/16ac5c21d1b8f214e3fc27589613eaf1016eb588))

## [3.4.0](https://github.com/DragonBishop/data_science_cluster/compare/v3.3.0...v3.4.0) - 2026-12-07

### 🚀 Features

- *(bash)* Use promtool to read status metrics split between node and cluster resources ([474cf8a](https://github.com/DragonBishop/data_science_cluster/commit/474cf8ad1a6fcba0ef2fc7dfc910a48b2df49c98))
- *(k3s)* Keep names clients store in the workstation kubeconfig ([6f4d617](https://github.com/DragonBishop/data_science_cluster/commit/6f4d617d8a149d9e892b30b627ebcb65696e8b04))
- *(databases)* Declare the owner roles as CNPG DatabaseRoles ([197072c](https://github.com/DragonBishop/data_science_cluster/commit/197072c8789bc07440943331727d299cd73093a6))
- *(databases)* Run PostgreSQL on the CNPG minimal image with extension images ([b66a30c](https://github.com/DragonBishop/data_science_cluster/commit/b66a30c2a626cbd46372427ccd3e05982bc6af65))

### 🐛 Bug Fixes

- *(bash)* Wait for the CNPG operator before resuming scheduled backups ([094aff1](https://github.com/DragonBishop/data_science_cluster/commit/094aff182cd8b65f84705015643538f5ed4c892c))
- *(openbao)* Warn that lost seal keys and tokens lock out OpenBao ([8f9fd75](https://github.com/DragonBishop/data_science_cluster/commit/8f9fd75fb23cd4ec288d8cba20ac86e9a2ef43b2))
- *(databases)* Let Flux remove Cluster fields the bootstrap Job created ([3cc0fb0](https://github.com/DragonBishop/data_science_cluster/commit/3cc0fb05572ab0cc966f5188bb2cdff33e229004))
- *(k3s)* Give PostgreSQL time to stop at a host shutdown ([a343396](https://github.com/DragonBishop/data_science_cluster/commit/a34339603717635943dcac06013a55dda2e31e98))

### 📚 Documentation

- Show dnf errors in the config-manager install step ([68e3534](https://github.com/DragonBishop/data_science_cluster/commit/68e353469372fca244f18179ee7c0c543d98bf10))
- Describe the CNPG resources, per-OS e2e and workstation kubeconfig ([2ffd755](https://github.com/DragonBishop/data_science_cluster/commit/2ffd755427579a4f5ec1f5f6278af4d53023234a))

### ♻️ Refactor

- *(bash)* Hibernate and resume postgres-cluster with kubectl cnpg ([5bfb764](https://github.com/DragonBishop/data_science_cluster/commit/5bfb7645238d1cb2a4d36d95770c0857c22881b5))
- *(databases)* Split databases-backups.yaml by resource ([17acd95](https://github.com/DragonBishop/data_science_cluster/commit/17acd957dc5a862da1921e94318631e0959d1606))

### 🧪 Testing

- *(molecule)* Streamline PKI rotation checks ([ab4a786](https://github.com/DragonBishop/data_science_cluster/commit/ab4a7860e02799bf8d4cddfe88370a5968089d00))

### ⚙️ Miscellaneous Tasks

- Trim comments across repository ([0866ebf](https://github.com/DragonBishop/data_science_cluster/commit/0866ebfc73fcf479d51159d9d24af738fcf1492a))
- Add cluster-tools, cluster-test and cluster-diagnostics actions ([e722852](https://github.com/DragonBishop/data_science_cluster/commit/e72285204243662f842272f1b3588bd3c0774887))
- Add cluster-vm-start and cluster-vm-load actions ([6b5b217](https://github.com/DragonBishop/data_science_cluster/commit/6b5b217bff2ed085d3a1a50f62ecf5aca8033cd8))
- Replace e2e.yml with per-OS e2e workflows ([b377855](https://github.com/DragonBishop/data_science_cluster/commit/b377855e63b6f9141492a406affad9b18464a989))
- Run ZAP from a cluster-zap action ([65e8cd0](https://github.com/DragonBishop/data_science_cluster/commit/65e8cd029c38a1d173ee0f968251d59feab0f085))
- *(renovate)* Group updates by component area ([ab0df2a](https://github.com/DragonBishop/data_science_cluster/commit/ab0df2a83dd3842c8db5e0a9214281c89115e07b))

## [3.3.0](https://github.com/DragonBishop/data_science_cluster/compare/v3.2.0...v3.3.0) - 2026-12-07

### 🐛 Bug Fixes

- *(image-build)* Get image-build through fetch, plan and build ([4fe3ed2](https://github.com/DragonBishop/data_science_cluster/commit/4fe3ed2f8a602f631ff8de45a8461d26d5be6307))
- *(devcontainer)* Clear the image-build scan findings ([d355da3](https://github.com/DragonBishop/data_science_cluster/commit/d355da3729dca0a916b4807d27f6ecd5d7788e5f))

### 📚 Documentation

- Describe ansible-core, Python 3.15, the collection requirements and the image-build SVID name ([fda16ac](https://github.com/DragonBishop/data_science_cluster/commit/fda16ac2be5d9e822fcf1d9fb08d11beccd5da17))

## [3.2.0](https://github.com/DragonBishop/data_science_cluster/compare/v3.1.0...v3.2.0) - 2026-12-07

### ♻️ Refactor

- *(ansible)* Run the bootstrap and rotation playbooks as role lists ([fa88e0e](https://github.com/DragonBishop/data_science_cluster/commit/fa88e0ef69690602794ecee7e7c728b889339c54))

### ⚙️ Miscellaneous Tasks

- Test the OpenBao credentials handler and switch the devcontainers to ty ([ec049e4](https://github.com/DragonBishop/data_science_cluster/commit/ec049e4addc590669b207e87331ab35a1983151d))

## [3.1.0](https://github.com/DragonBishop/data_science_cluster/compare/v3.0.0...v3.1.0) - 2026-12-07

### 🐛 Bug Fixes

- *(ansible)* Ask for the bootstrap secrets first and report only OpenBao's credentials ([ddb41ae](https://github.com/DragonBishop/data_science_cluster/commit/ddb41aed0869ec3a4da7f3d4aa99cc606c7325f8))
- *(workstation-trust)* Accept y/n answers and write the Postgres CA ([67c7f9a](https://github.com/DragonBishop/data_science_cluster/commit/67c7f9a88aa28deb35616a2197618b9f012c04fa))

### 📚 Documentation

- Describe the up-front prompts, the trust answers and the Postgres CA file ([f56f14f](https://github.com/DragonBishop/data_science_cluster/commit/f56f14f1261c184423883e7ea817ef8522b40851))

### ♻️ Refactor

- *(ansible)* Remove the SPIRE rotation diagnostics ([c4a952f](https://github.com/DragonBishop/data_science_cluster/commit/c4a952f006aef69468dd4dfecf20e6c47055e34d))

## [3.0.0](https://github.com/DragonBishop/data_science_cluster/compare/v2.9.0...v3.0.0) - 2026-12-01

### 🚀 Features

- *(k3s)* Pull images by Zot's own hostname ([aec98db](https://github.com/DragonBishop/data_science_cluster/commit/aec98dbd1dec3f75f5f58492eeeb687b55b496c3))
- *(openbao)* Add cert auth for image-build and a desktop issuer role for observability ([1eaa662](https://github.com/DragonBishop/data_science_cluster/commit/1eaa66210d1cc2418a5763629941b96db370e18a))
- *(zot)* Let tekton-builder push to images/** and keep 10 tags ([2ef0c37](https://github.com/DragonBishop/data_science_cluster/commit/2ef0c37de25aa932bf18c10645ed3b35f34a5043))
- *(tekton)* Configure identity and access for image builds ([7e686a2](https://github.com/DragonBishop/data_science_cluster/commit/7e686a24408f58f9d1142da7d7e9d2232ffe3d4c))
- *(tekton)* Fetch and verify Flux source artifacts ([e305c7d](https://github.com/DragonBishop/data_science_cluster/commit/e305c7d3ec5140826f5882d2b56435e2381f0bfe))
- *(tekton)* Build, scan, and push images to Zot ([0c36d3d](https://github.com/DragonBishop/data_science_cluster/commit/0c36d3d233d97f73401561af047e5c4ab2e51d50))
- *(tekton)* Orchestrate image builds from GitRepository artifacts ([38ba103](https://github.com/DragonBishop/data_science_cluster/commit/38ba103f14632db3bc3bf6d848145bcc47159c8d))
- *(tekton)* Start image-build on new GitRepository artifacts ([5848cb0](https://github.com/DragonBishop/data_science_cluster/commit/5848cb0052dec802d1040823aea0ba745bb156b1))
- *(prometheus)* Serve Prometheus to the workstation on 127.0.0.1:12002 ([a5dad92](https://github.com/DragonBishop/data_science_cluster/commit/a5dad92ac056ae60ddbf8dbfdcf3a70eff00fab4))
- *(just)* Run status from status.sh and start core-test and image-build with tkn ([b3f6a74](https://github.com/DragonBishop/data_science_cluster/commit/b3f6a74236d827a08a9514fe26f4d772dc68e9f8))
- *(workstation-trust)* Trust the CAs on CachyOS ([9ff60af](https://github.com/DragonBishop/data_science_cluster/commit/9ff60af3cde4054342531b8b9815741805614513))
- *(seaweedfs)* [**breaking**] Run SeaweedFS in the chart's all-in-one mode ([292f453](https://github.com/DragonBishop/data_science_cluster/commit/292f453e11e3ae82c0328354749af29b0ad6886c))
- *(opentofu)* Own SeaweedFS's S3 admin key pair in OpenTofu ([82ddd94](https://github.com/DragonBishop/data_science_cluster/commit/82ddd94cce7c031d9828cc7f236274bc0da788ed))
- *(opentofu)* Prompt for the Grafana and SeaweedFS admin passwords ([5cec34a](https://github.com/DragonBishop/data_science_cluster/commit/5cec34a72950308c848cc738f82ba4494013931f))
- *(seaweedfs)* Serve the admin UI on localhost:12003 ([b61f750](https://github.com/DragonBishop/data_science_cluster/commit/b61f750da5b5299b70ea734c89e570c383bb1ab1))
- *(uninstall)* Delete the old OpenBao's S3 users from kept SeaweedFS storage ([989a9dc](https://github.com/DragonBishop/data_science_cluster/commit/989a9dc9fc2aded3063118297b92bab3ea6c17a6))
- *(devcontainer)* Install the devcontainers' CLIs from cluster-config pins ([d232724](https://github.com/DragonBishop/data_science_cluster/commit/d23272401f121aa91ba732e56f14600894091992))
- *(image-build)* Build the cluster devcontainer into Zot ([738132a](https://github.com/DragonBishop/data_science_cluster/commit/738132adb2bb6865459cdb249685281718314df2))
- *(devcontainer)* Add the devcontainer namespace's egress policy and RBAC ([11fc4a5](https://github.com/DragonBishop/data_science_cluster/commit/11fc4a5f18ca2c9d3e1a072c0cf377e223afb25e))
- *(k3s)* Remove images unused for KUBELET_IMAGE_MAXIMUM_GC_AGE ([0c8e3fa](https://github.com/DragonBishop/data_science_cluster/commit/0c8e3fa82f500179e16aa7677d978e76f3a5ce93))
- *(devcontainer)* Start the in-cluster devcontainer on demand with a persistent workspace ([60ba4b9](https://github.com/DragonBishop/data_science_cluster/commit/60ba4b9c7650c1775714d1e33683599396baef5e))
- *(opentofu)* [**breaking**] Issue the PKI from generations of roots ([e4ff5bc](https://github.com/DragonBishop/data_science_cluster/commit/e4ff5bc5a415dd18bd76a7b1ad81f10f99c689ec))
- *(ansible)* Move the cluster onto new PKI generations with just trust-rotate ([2118eb6](https://github.com/DragonBishop/data_science_cluster/commit/2118eb6b9f586fa32ea9233a03145c990cad9f58))

### 🐛 Bug Fixes

- *(observability)* Send alerts over HTTPS and scrape the API server and kubelet by token ([f832e90](https://github.com/DragonBishop/data_science_cluster/commit/f832e906db02ea818cf039468b2fc3a37e55cada))
- *(ansible)* Read OpenBao's status through kubectl exec and guard the admin login steps ([998b892](https://github.com/DragonBishop/data_science_cluster/commit/998b892c21a445c40044f0bf30de01416f16da4a))
- *(ansible)* Preserve trust generation order ([e64b5db](https://github.com/DragonBishop/data_science_cluster/commit/e64b5db6942b16c05db6ed17704857a4483cc1ce))

### 📚 Documentation

- Describe image-build, the Prometheus UI and status.sh ([807640d](https://github.com/DragonBishop/data_science_cluster/commit/807640d0fc2913a58b6bad4d8ae8339bbe994471))
- Describe the tekton-ci namespace, the openbao and tetragon-policies Kustomizations and the bats tests ([992a21d](https://github.com/DragonBishop/data_science_cluster/commit/992a21d9974249ffb2bcde081e511f67f629cff1))
- Describe SeaweedFS all-in-one and devcontainer publishing ([c22b6f2](https://github.com/DragonBishop/data_science_cluster/commit/c22b6f27d5c32f94a721f57359fba4a7f1c27ca0))
- Describe PKI rotation through generations ([ba0fce0](https://github.com/DragonBishop/data_science_cluster/commit/ba0fce00df39afa05bbe252052cdb10249793c30))

### ♻️ Refactor

- *(core-test)* Check Zot with one request per step ([a46239e](https://github.com/DragonBishop/data_science_cluster/commit/a46239ed4aa2f2c4c69e6e42175ac05d7c723117))
- *(flux)* Merge the patches the four controllers share ([e09e7c1](https://github.com/DragonBishop/data_science_cluster/commit/e09e7c169c837d691e182ff935b0c313e9ba866c))
- *(openbao)* Deploy server/ and security/ from one openbao Kustomization ([28e18c3](https://github.com/DragonBishop/data_science_cluster/commit/28e18c325258f84c3213d448a6912c0f67f58895))
- *(tekton)* Run workloads in tekton-ci and the controllers and Dashboard in tekton-pipelines ([d2d8605](https://github.com/DragonBishop/data_science_cluster/commit/d2d86056a8fb588ce7da242f5ab57ec298a11ee0))
- *(tetragon)* Apply the TracingPolicy and its alert rule from tetragon-policies ([09a5152](https://github.com/DragonBishop/data_science_cluster/commit/09a515242b9cdfd2945616197164e30e86194a85))
- *(openbao)* [**breaking**] Remove the Raft snapshot chain ([8f6d76d](https://github.com/DragonBishop/data_science_cluster/commit/8f6d76de5babe7928316131af19c64add8c54dbe))

### 🧪 Testing

- *(bash)* Run the cluster scripts against fake commands with bats ([5e20100](https://github.com/DragonBishop/data_science_cluster/commit/5e2010057a2fa6e9499c24ccb82b2c9ad5f579ee))
- *(e2e)* Pass the typed admin passwords and run ZAP only on dispatch ([2c12667](https://github.com/DragonBishop/data_science_cluster/commit/2c1266702ecac1576a5b05d345edb5a7ff596870))
- *(molecule)* Rotate the PKI in the full-playbook scenario ([d9a1a8d](https://github.com/DragonBishop/data_science_cluster/commit/d9a1a8dc191db7e5a4353bd5bd7d3b0a04574dda))

### ⚙️ Miscellaneous Tasks

- *(deps)* Require pgiscluster 0.5.1 ([34ac361](https://github.com/DragonBishop/data_science_cluster/commit/34ac3614da70b35c22b41f6e4c18a25cf8543ac6))
- *(devcontainer)* Publish the cluster devcontainer to GHCR ([57021ad](https://github.com/DragonBishop/data_science_cluster/commit/57021ad7962026e12756d388295a08f59e9200bd))
- *(release)* Relabel prior releases as 2.7.0 through 2.9.0 ([490727d](https://github.com/DragonBishop/data_science_cluster/commit/490727d537fb2b61f3faef408f3d4e80ad933f42))

## [2.9.0](https://github.com/DragonBishop/data_science_cluster/compare/v2.8.0...v2.9.0) - 2026-11-30

### 🚀 Features

- *(observability)* Allow Grafana plugin downloads and enable Loki patterns ([3d2660c](https://github.com/DragonBishop/data_science_cluster/commit/3d2660c20f7ea02215ea161066e189bd5e3e61ae))
- *(zot)* Serve Zot's web UI and open it with just ui zot ([d5cfcd5](https://github.com/DragonBishop/data_science_cluster/commit/d5cfcd52362445c13095d28af2edd75980c1a724))
- *(firewall)* Configure ufw on Arch ([351019c](https://github.com/DragonBishop/data_science_cluster/commit/351019c96929c4a0e943e4c1fc6c4e9ebd297eb2))
- *(workstation-trust)* Trust the CAs on Arch ([aed6983](https://github.com/DragonBishop/data_science_cluster/commit/aed69832d554bf2c1c966840b5e6957f17fdae94))
- *(postgres)* Add PgBouncer transaction pooling ([256f201](https://github.com/DragonBishop/data_science_cluster/commit/256f2017026116ccf296b54221062a5ebe0909e5))

### 🐛 Bug Fixes

- *(k3s)* Stop pods gracefully at shutdown and collect terminated pods ([20d213e](https://github.com/DragonBishop/data_science_cluster/commit/20d213edfe2b0d6586a2117075f3a3f6fcc252a7))
- *(bash)* Drain the node on stop and uncordon it on start ([55ec9b9](https://github.com/DragonBishop/data_science_cluster/commit/55ec9b945fbab7e89fd4ec7b8fc6b43223a8ab19))
- *(ansible)* Run core-test only when Flux is provisioned ([938987f](https://github.com/DragonBishop/data_science_cluster/commit/938987f53165e263bfd07a59e830041895a1eaa9))
- Queue Cilium endpoint creation and mark the SeaweedFS master ready sooner ([b67f7eb](https://github.com/DragonBishop/data_science_cluster/commit/b67f7ebdc66c868dd64cacb6bc6afad1c0b371bc))
- *(observability)* Verify the kubelet's certificate and drop duplicate k3s series ([11d21be](https://github.com/DragonBishop/data_science_cluster/commit/11d21bede37fecc051e60b4d90f30c4758214a46))
- Size requests from observed use and turn off Pipelines-as-Code ([dae0c28](https://github.com/DragonBishop/data_science_cluster/commit/dae0c28dba8532f7a2be69507ef50e6dbbd2357c))
- Tighten Grafana and Zot browser security from the ZAP report ([b2b0dcb](https://github.com/DragonBishop/data_science_cluster/commit/b2b0dcbaf9f60e007b3c6f990fedbbd717618a77))
- *(metrics)* Restrict PostgreSQL monitoring to instance pods ([946196b](https://github.com/DragonBishop/data_science_cluster/commit/946196bee3a0a40a28cf97f19581571fd618a288))

### 📚 Documentation

- Describe node drain, core-test tagging, Grafana egress and Loki patterns ([a5c399e](https://github.com/DragonBishop/data_science_cluster/commit/a5c399ef14ac48824bfab49f591840cdd39d558a))
- Describe the kubelet monitor, Flux memory patch and Pipelines-as-Code setting ([c38354b](https://github.com/DragonBishop/data_science_cluster/commit/c38354b4547d968957e10aba375998e910850664))
- Describe the Arch e2e job and ufw on Arch ([72e4be2](https://github.com/DragonBishop/data_science_cluster/commit/72e4be262d1790ed9069cc3cea4c6966125b1ada))
- List ZAP in the README ([5e1bb7c](https://github.com/DragonBishop/data_science_cluster/commit/5e1bb7c96466337f0b3e1b8b1828c57c818d5319))

### ♻️ Refactor

- Merge repeated rules and blocks and drop chart defaults ([4ee1f83](https://github.com/DragonBishop/data_science_cluster/commit/4ee1f83ca73f0ce0714f4a01e9700444386a6250))
- *(triggers)* Remove tekton-triggers-admission.yaml and replace with el-flux-events-otel secret. ([fa24123](https://github.com/DragonBishop/data_science_cluster/commit/fa24123729246f06563b5dfc3a179535c4d9270c))
- *(ansible)* Print the Grafana login only when it exists ([03bb5e8](https://github.com/DragonBishop/data_science_cluster/commit/03bb5e818ce022207b01373fe0fc2e23cbfdda2a))

### ⚙️ Miscellaneous Tasks

- *(e2e)* Bootstrap in an Arch Lima VM ([77c253c](https://github.com/DragonBishop/data_science_cluster/commit/77c253cc3c1e4c9e7fe68d3242502c2d90514e29))
- *(e2e)* Scan the cluster's web UIs with ZAP ([6c50ac5](https://github.com/DragonBishop/data_science_cluster/commit/6c50ac5b78c91e496f150ed909cfe09f761e6007))
- *(e2e)* Give ZAP's passive scan more time than its active scans ([3ddf1ec](https://github.com/DragonBishop/data_science_cluster/commit/3ddf1ec93ab06b95879f6eff4a3f3ce74241a7a0))

## [2.8.0](https://github.com/DragonBishop/data_science_cluster/compare/v2.7.0...v2.8.0) - 2026-11-22

### 🚀 Features

- *(ansible)* Add the workstation_trust playbook ([70e5552](https://github.com/DragonBishop/data_science_cluster/commit/70e55523d2e531603173f1ad22711f91ccd51d66))

### 🐛 Bug Fixes

- *(ansible)* Print credentials at the end of every run ([d2f388e](https://github.com/DragonBishop/data_science_cluster/commit/d2f388eb1178b448ae0622c982e5f006bc0b8db6))
- *(k3s)* Raise the host's inotify limits ([ffba094](https://github.com/DragonBishop/data_science_cluster/commit/ffba094f525b3c2b0494b2a7fec4e9c7a5f934ba))

### 📚 Documentation

- Describe the workstation_trust playbook, inotify limits and just ui grafana ([5604137](https://github.com/DragonBishop/data_science_cluster/commit/560413723f22975e773a0cfc45b9c2b335481ba0))

## [2.7.0](https://github.com/DragonBishop/data_science_cluster/compare/v1.2.0...v2.7.0) - 2026-11-22

### 🚀 Features

- Add CILIUM_HELM_RETRIES configuration for Helm installation retries ([0400fed](https://github.com/DragonBishop/data_science_cluster/commit/0400fed664f9cfa0ef42c6681c3f0277737e16c3))
- [**breaking**] Replace Vault with OpenBao ([f44929d](https://github.com/DragonBishop/data_science_cluster/commit/f44929df60fdcc0fb428f5bc27f710fbe64725e1))
- [**breaking**] Replace Vault Secrets Operator with External Secrets Operator ([75b4f43](https://github.com/DragonBishop/data_science_cluster/commit/75b4f432ea23d467c0b0973bac784655b56b6003))
- *(network)* [**breaking**] Apply a default-deny baseline with named additional policies ([c8d65c3](https://github.com/DragonBishop/data_science_cluster/commit/c8d65c345c88c838e17afc73ee29fe5d000e4615))
- *(preflight)* Enhance kubectl checks and version validation in preflight script ([c9bd523](https://github.com/DragonBishop/data_science_cluster/commit/c9bd523d22015e204651f3d4045921b07b98c43b))
- *(tekton)* Add Tekton results database and update kustomization ([684815a](https://github.com/DragonBishop/data_science_cluster/commit/684815aa366c10092e150c51192604a91be68658))
- *(tofu)* Add Tekton results role and policy for database access ([60d8766](https://github.com/DragonBishop/data_science_cluster/commit/60d876626f085aa5d8e5e51304424a3a807474c7))
- *(tekton)* Add Tekton Results secrets and configuration for OpenBao integration ([21df48b](https://github.com/DragonBishop/data_science_cluster/commit/21df48bc5a2e2bb25e462f635af75fd3d61e6027))
- *(tekton)* Add TLS certificate configuration for Tekton Results API ([1dbf99e](https://github.com/DragonBishop/data_science_cluster/commit/1dbf99e9bda64923936cc5fc572df227564fa6dd))
- *(tekton)* Update Tekton Results configuration and network policy for database access ([f4f10de](https://github.com/DragonBishop/data_science_cluster/commit/f4f10ded42cd7b6253c4f5736effd9b4f5de3587))
- *(tekton)* Mint new Tekton Results database credentials on every pod start ([e35fd39](https://github.com/DragonBishop/data_science_cluster/commit/e35fd395966b6e2ae6fb3a3b2f87f718f574378c))
- *(ansible)* Ask for the OpenBao root token up front, only when OpenBao is already initialized ([19fe99b](https://github.com/DragonBishop/data_science_cluster/commit/19fe99b5f4c41c6f2509d9585b70fea3d89e9e4e))
- *(ansible)* Verify what terraform/openbao configured after each apply ([7739979](https://github.com/DragonBishop/data_science_cluster/commit/7739979284344bad718fca176943e56cebd51ae1))
- *(tekton)* Allow run egress to GitHub and PyPI, set run defaults ([d5c4e9f](https://github.com/DragonBishop/data_science_cluster/commit/d5c4e9f8ac5697340ef6b8383a7c00b26d2f6fd1))
- *(cilium)* Receivers name every caller, from their own namespace too ([e46f23e](https://github.com/DragonBishop/data_science_cluster/commit/e46f23e0b90f1178f00012de1d7270e265883e65))
- *(devcontainer)* Clone the repository from origin and pin the host tools ([c0de01e](https://github.com/DragonBishop/data_science_cluster/commit/c0de01e4ad3eb175f37d5824ae3b860b0c6fb043))
- *(trust-manager)* Publish the OpenBao CA bundles through trust-manager Bundles ([9190852](https://github.com/DragonBishop/data_science_cluster/commit/9190852c1b550c12ec918b17f6b1fd8c63d2b177))
- *(postgres)* Sign the Postgres server certificate with its own CA ([0d4adc4](https://github.com/DragonBishop/data_science_cluster/commit/0d4adc4acd70653d30250c8091cdcd65ba885d55))
- *(tekton)* Add the core-test Pipeline with the ca-bundles Task ([d7f474b](https://github.com/DragonBishop/data_science_cluster/commit/d7f474b1d3dfadc323a46b0400e9936642412651))
- *(ansible)* Install cert-manager, trust-manager and OpenBao before Flux ([6f9bc10](https://github.com/DragonBishop/data_science_cluster/commit/6f9bc10d05baf6e2ff7a681e06b2626285c94298))
- *(spire)* Install SPIRE before Flux with its CA signed by OpenBao's root ([fd6eb75](https://github.com/DragonBishop/data_science_cluster/commit/fd6eb7522996f7dbba8a6d7147737b55609cb26c))
- *(flux)* Require SPIFFE mTLS between the Flux controllers ([03f807f](https://github.com/DragonBishop/data_science_cluster/commit/03f807f2292118ac18a42a81451c4f8b627991f3))
- *(seaweedfs)* Require mTLS on gRPC between master, filer, volume and S3 ([6cae798](https://github.com/DragonBishop/data_science_cluster/commit/6cae798be7ef26c4f76f534d1833e4cc2058065d))
- *(postgres)* Let core_test log in with its SVID ([d13ddda](https://github.com/DragonBishop/data_science_cluster/commit/d13dddac5d35d8ab3f32564e3f74f14ad7b42bb0))
- *(spire)* Give core-test and rotate-credentials SVIDs ([24439db](https://github.com/DragonBishop/data_science_cluster/commit/24439dba858da4151e3632f709cf3aca491a72c4))
- *(openbao)* Replace ESO with SVID logins and a daily rotate-credentials CronJob ([4dd7114](https://github.com/DragonBishop/data_science_cluster/commit/4dd7114f902a3fc30a25feff8e49179a794fe99f))
- *(spire)* Close the server's metrics port and drop Prometheus's SPIFFE ID ([b1c89ab](https://github.com/DragonBishop/data_science_cluster/commit/b1c89abea80132520c0aa8f862e74f310a3f7baa))
- *(seaweedfs)* Serve HTTPS between master, filer, volume and S3 ([a3aac1e](https://github.com/DragonBishop/data_science_cluster/commit/a3aac1e63dc1e2fa8fcd6ddffaa4676e3c9491fe))
- *(preflight)* Print install and fix commands for missing tools and rules ([4391775](https://github.com/DragonBishop/data_science_cluster/commit/43917753e70085611b807e206aa91dacb5dcaca4))
- *(openbao)* Remove the rotate-credentials CronJob ([7ec8c5e](https://github.com/DragonBishop/data_science_cluster/commit/7ec8c5ea4ab7c1a2aca1ab596b936444e4adfb9f))
- *(openbao)* Run the CSI provider and download the secrets-aws plugin ([b9b84c6](https://github.com/DragonBishop/data_science_cluster/commit/b9b84c6ebe1d373413ba0f3a2f52645cb0a77a7c))
- *(secrets-store-csi-driver)* Install the Secrets Store CSI driver ([2c9dd35](https://github.com/DragonBishop/data_science_cluster/commit/2c9dd3584075092869bd4934bda7499a513c30eb))
- *(openbao)* Manage Barman's SeaweedFS key pairs and the CSI logins ([5b38c92](https://github.com/DragonBishop/data_science_cluster/commit/5b38c92d4bec1626a6b1ad90f2407b509a40ec1f))
- *(barman-cloud)* Read Barman's S3 key pair through the CSI driver ([5e07112](https://github.com/DragonBishop/data_science_cluster/commit/5e0711204a186d60a232a6e93a7d746f7279ab26))
- *(tekton)* Read Results' database login through the CSI driver ([fcd8716](https://github.com/DragonBishop/data_science_cluster/commit/fcd87165d95905d262e32cb8236fff1f0d791b23))
- *(cluster)* Track PostGIS image updates and document recovery ([6e03cca](https://github.com/DragonBishop/data_science_cluster/commit/6e03ccaf8bf83a791c9cff6e060cb3df3e2e6180))
- *(ansible)* Upgrade k3s to the pinned version and refuse downgrades ([f0bf28a](https://github.com/DragonBishop/data_science_cluster/commit/f0bf28a65b6d07ef5bbb1fc756ba524b98fa402a))
- *(postgres)* Bootstrap postgres-cluster from the backup archive ([9d823f5](https://github.com/DragonBishop/data_science_cluster/commit/9d823f54af76cfe8a18d9791eed21ff50d69fdad))
- *(tekton)* Restart Tekton Results when its database login rotates ([24672f1](https://github.com/DragonBishop/data_science_cluster/commit/24672f12237558aa3dec65cdd29d01e216717a7d))
- *(openbao)* Use Raft storage, static auto-unseal and scheduled snapshots ([ca78cbc](https://github.com/DragonBishop/data_science_cluster/commit/ca78cbcab755b3e9a401515a36c5684b965377f5))
- *(cluster)* Add Postgres standby and compress base backups ([1bf8329](https://github.com/DragonBishop/data_science_cluster/commit/1bf8329ee6043b8c69ef6b409e69657e5c86e393))
- *(preflight)* Install host CLIs from package repositories ([94dfd01](https://github.com/DragonBishop/data_science_cluster/commit/94dfd0181d367da8eae830eb18f9ec9fa26fb50e))
- *(tekton)* Add the fetch-source and flux-ready Tasks ([fbb215d](https://github.com/DragonBishop/data_science_cluster/commit/fbb215dfdc085b0a8061dec772e739e474a04fe2))
- *(tekton)* Add the OpenBao and PostgreSQL SVID login Tasks ([3e5c8fd](https://github.com/DragonBishop/data_science_cluster/commit/3e5c8fd562fe0eb118ecac4d1e01aa4d8a6cae85))
- *(tekton)* Run the new Tasks in core-test ([af7a08f](https://github.com/DragonBishop/data_science_cluster/commit/af7a08f5cb1c854f3eed53426d53e9f3306bb026))
- *(tekton)* Add the postgres-database-applied and workloads-ready Tasks ([658c19f](https://github.com/DragonBishop/data_science_cluster/commit/658c19fcf50bc400fe21e97e6924dfcdf3cb2cd8))
- *(tekton)* Check that OpenBao and PostgreSQL refuse logins without a client certificate ([0bdc698](https://github.com/DragonBishop/data_science_cluster/commit/0bdc698e0870d9c5d672b2e9e01f966f4cf36192))
- *(tekton)* Check client-certificate refusals and network-policy denials in core-test ([26aa963](https://github.com/DragonBishop/data_science_cluster/commit/26aa963690c78b5f4cd98a678d346ec21e5e34e4))
- *(tekton)* Log in as the data-science client, add code-quality, guard run ServiceAccounts ([47728b6](https://github.com/DragonBishop/data_science_cluster/commit/47728b6c41a60b028459b4a0a1ee2672313dce5c))
- *(tekton)* Run core-test and code-quality while Flux follows a pull request ([69e9655](https://github.com/DragonBishop/data_science_cluster/commit/69e9655432162e505fc2225b1cc8fa03940c0cde))
- *(ansible)* End every playbook run with core-test ([794b165](https://github.com/DragonBishop/data_science_cluster/commit/794b165d608354a6036a670833f53015dad25e7b))
- *(pki)* Add a constrained desktop CA and namespaced issuers ([d363c53](https://github.com/DragonBishop/data_science_cluster/commit/d363c53308415734f262ddd936c9cbcc25a66435))
- *(gateway)* Issue edge certificates from the desktop CA ([12ae3b6](https://github.com/DragonBishop/data_science_cluster/commit/12ae3b6bd51a48f8e5108cd344fbe90f6d5b9629))
- *(bootstrap)* Prompt to trust the desktop and OpenBao CAs ([47bede4](https://github.com/DragonBishop/data_science_cluster/commit/47bede47cc3628299b0828d1eadac34518a81300))
- *(hubble)* [**breaking**] Serve the UI over HTTPS on localhost:12000 ([f976bc8](https://github.com/DragonBishop/data_science_cluster/commit/f976bc8e5b126d55534c6ef94817887b08b06eec))
- *(tekton)* Serve the Dashboard over HTTPS on localhost:12001 ([c9f26d0](https://github.com/DragonBishop/data_science_cluster/commit/c9f26d0a2b8bccb67574c76ea9ace78bb456edb8))
- *(just)* Add ui and core-test recipes ([059fac0](https://github.com/DragonBishop/data_science_cluster/commit/059fac0e11f89aebb2ea73bcf8aec1476438070e))
- *(metrics)* Add Prometheus, Alertmanager, and Grafana ([b793cd7](https://github.com/DragonBishop/data_science_cluster/commit/b793cd7011c5fa3ea15e69c430856c252358ac46))
- *(metrics)* Serve Cilium and Hubble metrics over TLS ([a2a977e](https://github.com/DragonBishop/data_science_cluster/commit/a2a977ea43605e1e0df285fb8fff8725cf8fe261))
- *(metrics)* Serve OpenBao metrics on a dedicated TLS listener ([f97b4ac](https://github.com/DragonBishop/data_science_cluster/commit/f97b4ac7a49647906f6f5f67806a0e49cd6301b7))
- *(metrics)* Serve SPIRE metrics over TLS ([17adc16](https://github.com/DragonBishop/data_science_cluster/commit/17adc164fdd48614b352d73277bbdc54efbe759f))
- *(metrics)* Serve PostgreSQL and CloudNativePG metrics over TLS ([a278035](https://github.com/DragonBishop/data_science_cluster/commit/a278035790a4221ab730f556d976f0273bb77c66))
- *(metrics)* Secure Flux, trust-manager, SeaweedFS, and CSI metrics ([df48533](https://github.com/DragonBishop/data_science_cluster/commit/df48533faf01b75633e721490047e846f36487f4))
- *(metrics)* Serve cert-manager metrics over TLS ([7fd0bd8](https://github.com/DragonBishop/data_science_cluster/commit/7fd0bd8adee1b8bcbbe65752614a57f2e0911ea6))
- *(metrics)* Export Tekton telemetry to Prometheus over TLS ([b9ac370](https://github.com/DragonBishop/data_science_cluster/commit/b9ac37003abe50b8f2426f7c7609a280ad76f9d2))
- *(metrics)* Alert on stale backups and credential rotation failures ([1ff2648](https://github.com/DragonBishop/data_science_cluster/commit/1ff2648d5ca0319aaf4c04c801e771cd7bbb2274))
- *(ops)* Show firing alerts and failed scrapes in just status ([83ceaa9](https://github.com/DragonBishop/data_science_cluster/commit/83ceaa9a3f46d269c8a87a99f035c2d5a20f5731))
- *(storage)* Provision Loki’s SeaweedFS bucket and credentials ([6d51d69](https://github.com/DragonBishop/data_science_cluster/commit/6d51d69bcd40f213b5667774293e24cf5578117a))
- *(observability)* Deploy Loki ([d198fa2](https://github.com/DragonBishop/data_science_cluster/commit/d198fa2ccca951a613f69bc66f5b77a04d8a6205))
- *(observability)* Collect Kubernetes logs with Alloy ([5b1ddc1](https://github.com/DragonBishop/data_science_cluster/commit/5b1ddc1ecf39f731b553c067bf54ae13e8a6ea6a))
- *(observability)* Add Loki as a Grafana datasource ([0de7b77](https://github.com/DragonBishop/data_science_cluster/commit/0de7b772eac5db3cf13a3e1d41c6ef8c06fd4721))
- *(observability)* Add Tetragon runtime monitoring ([0e38ee8](https://github.com/DragonBishop/data_science_cluster/commit/0e38ee8dd22d87c3039e2ac040d98a8b2833267f))
- *(uninstall)* Allow selective removal of persistent data ([9b91f74](https://github.com/DragonBishop/data_science_cluster/commit/9b91f74fa3d8c53ae06bed890d1a5ca8316cfc5d))
- *(ops)* Add OpenBao shell login and simplify cluster recipes ([a49790b](https://github.com/DragonBishop/data_science_cluster/commit/a49790bb6495c6ff93742bfca385f35a673909cf))
- *(openbao)* Provision Zot S3 access and push credentials ([3cf0f89](https://github.com/DragonBishop/data_science_cluster/commit/3cf0f8997a7242ead73cf291758ef1b6e4629c17))
- *(zot)* Add cluster-config vars and zot namespace ([f90cc2b](https://github.com/DragonBishop/data_science_cluster/commit/f90cc2b3a375268a88dea0136cf0e206de4edda9))
- *(zot)* Add Zot ServiceAccount, CSI credentials, network policy and storage prereqs ([a846dc9](https://github.com/DragonBishop/data_science_cluster/commit/a846dc91a86fbbe668a28bf4fe0a49b42e12a90a))
- *(zot)* Add HelmRelease, TLS certificate and Gateway route ([11852a7](https://github.com/DragonBishop/data_science_cluster/commit/11852a71bba7a1aa3d53e9d3bc9f1b92f0dcea74))
- *(zot)* Add Flux Kustomization and uninstall cleanup ([95358dc](https://github.com/DragonBishop/data_science_cluster/commit/95358dc6aec15242131fa9501c9809d24817cab2))
- *(k3s)* Configure Zot as the cluster mirror registry ([9d27f88](https://github.com/DragonBishop/data_science_cluster/commit/9d27f88cdab3263e9b2be93e71bf75cd83e56081))

### 🐛 Bug Fixes

- *(uninstall)* Leave bpffs mounted and require a reboot before reinstalling ([79c38c5](https://github.com/DragonBishop/data_science_cluster/commit/79c38c5caa4fcd13ff61431668fd8f7f3df51e45))
- *(flux)* Apply ESO secrets and Cilium Helm values before their consumers ([d93a401](https://github.com/DragonBishop/data_science_cluster/commit/d93a4012b283b0c5594347292958ee190a0cabdf))
- *(seaweedfs)* Keep master and filer data under SEAWEEDFS_HOST_PATH ([222086d](https://github.com/DragonBishop/data_science_cluster/commit/222086daf222f790310f561805bfbe8ec727ce9f))
- *(cilium)* Audit network policy and add LocalDirectPolicy for bao ([e2c8107](https://github.com/DragonBishop/data_science_cluster/commit/e2c8107d4ef28f39ac267ca2fc47a4e2ebb17cd7))
- *(just)* Keep the PostgreSQL root certificate under ~/.config/postgresql ([7738fc3](https://github.com/DragonBishop/data_science_cluster/commit/7738fc3e759dce10bc846aaf32a536f7e3e89e69))
- *(ansible)* Prompt for the OpenBao root token when none is available ([0a74cd0](https://github.com/DragonBishop/data_science_cluster/commit/0a74cd029034c1ebd5b377d4530c0a2fe93303cb))
- *(flux)* Reconcile SeaweedFS before databases so the backup bucket exists first ([7ef7be1](https://github.com/DragonBishop/data_science_cluster/commit/7ef7be1e90cc5d514a31cbf9a07b78bcbb6cd1f6))
- *(ansible)* Stop reporting changes on every bootstrap re-run ([a5130c1](https://github.com/DragonBishop/data_science_cluster/commit/a5130c14727f9b6cd0e5d62ff3408ce0d2200344))
- *(flux)* Deploy the dynamic PostGIS credentials with postgis-cluster ([05ea96f](https://github.com/DragonBishop/data_science_cluster/commit/05ea96f75b1da256f322c9a2d6f1543f9911f57d))
- *(bash)* Read cluster-config values from the ConfigMap kustomize builds ([5184d78](https://github.com/DragonBishop/data_science_cluster/commit/5184d7838bd7ee25862166bd7398cb06a295e16f))
- *(k3s)* Give the bootstrap user write access to the kubeconfig ([a386644](https://github.com/DragonBishop/data_science_cluster/commit/a386644932c48be16972e7e0a9866da9c7bf5821))
- Update dependencies and versions. ([5e21ace](https://github.com/DragonBishop/data_science_cluster/commit/5e21acef0f391177ae1ac142be3a0b61c5fd7741))
- *(just)* Install Ansible collections before bootstrap ([30422ba](https://github.com/DragonBishop/data_science_cluster/commit/30422ba3d896a5aeaa5910ea9b092647977d8a7c))
- Update e2e workflow and sync tasks to use FLUX_GIT_BRANCH for dynamic branch handling ([be61f5e](https://github.com/DragonBishop/data_science_cluster/commit/be61f5e7b32718882543e033f075dc1830ebf0f2))
- Set SeaweedFS resources and raise Cilium and OpenBao requests ([5f9bc38](https://github.com/DragonBishop/data_science_cluster/commit/5f9bc3867f89881733f33c71a2de4bc722f2e7d5))
- *(ansible-lint)* Lint the collection offline from the repository root ([7f0032c](https://github.com/DragonBishop/data_science_cluster/commit/7f0032c6208659234b48b12be6082e4ed85e3ab0))
- *(cilium)* Keep the API port in cluster-default a string ([eb65380](https://github.com/DragonBishop/data_science_cluster/commit/eb65380d3cd133bbfca9f5dc5ead3693337d9cb2))
- *(start-cluster)* Wait for OpenBao to answer before unsealing ([2fae29e](https://github.com/DragonBishop/data_science_cluster/commit/2fae29ee0c0fe3cc071e382bebc1c6952be15d78))
- *(renovate)* Track cluster-config pins through timestamped datasources ([347bf88](https://github.com/DragonBishop/data_science_cluster/commit/347bf88833f6e71735ad4fa7734d63e94201a8e0))
- *(ansible)* Apply the baseline network policy before the workloads installed ahead of Flux ([8649e9f](https://github.com/DragonBishop/data_science_cluster/commit/8649e9f5337ba89e93c4ff3ad615ee070a6d6c00))
- *(e2e)* Stabilize OpenBao PKI and Postgres verification ([899c44e](https://github.com/DragonBishop/data_science_cluster/commit/899c44ee8beafdef3a75a48252593d279d784931))
- Prevent CSI token expiry from revoking backup credentials (#76) ([75a691c](https://github.com/DragonBishop/data_science_cluster/commit/75a691cdf6615c3dca102b547c04893bedd7f869))
- *(cert-manager)* Restrict issuer token requests (#78) ([b803f60](https://github.com/DragonBishop/data_science_cluster/commit/b803f60f3c95eaa6ac88753d37215c23790eccc3))
- *(firewall)* Narrow Fedora host exposure ([69114d8](https://github.com/DragonBishop/data_science_cluster/commit/69114d8029ae098dcc20425f03c56ce4e09ee2d3))
- *(gateway)* Use cluster.internal for shared TLS ([08adafd](https://github.com/DragonBishop/data_science_cluster/commit/08adafdaa91b2f041c887a60b8a280a9e978d9ee))
- *(gateway)* Require namespace approval for routes ([ea4be1b](https://github.com/DragonBishop/data_science_cluster/commit/ea4be1ba9d53d178cd1e3e36b451046015951663))
- *(network)* Require receiver permission for Gateway traffic ([a097a11](https://github.com/DragonBishop/data_science_cluster/commit/a097a119b5fa17d3fc4d9a8f0dbd488caa6836e9))
- *(pki)* Constrain the shared certificate signing profile ([532dfbf](https://github.com/DragonBishop/data_science_cluster/commit/532dfbf649a54cac3730dc22792463e2a43d99b7))
- *(security)* Remove cached OpenBao login and consolidate access policy ([9905e7c](https://github.com/DragonBishop/data_science_cluster/commit/9905e7c406ad85619360354e3081ea01d996eff1))
- *(openbao)* Verify PostgreSQL server certificates ([33d2f0f](https://github.com/DragonBishop/data_science_cluster/commit/33d2f0f4abed130c9dc6c2d024f443dae3e0ddaa))
- *(postgres)* Scope workload data access to its database ([7409ec0](https://github.com/DragonBishop/data_science_cluster/commit/7409ec0b5b6bb016620151d0a53d9f07c95ebf4d))
- *(seaweedfs)* Remove cluster-wide pod permissions ([8804e65](https://github.com/DragonBishop/data_science_cluster/commit/8804e654788bc9bd839bdb80f852963743f92321))
- *(csi)* Use kubelet tokens for OpenBao mounts ([292b713](https://github.com/DragonBishop/data_science_cluster/commit/292b713557c1d6dab1e0bcc29117f07f843a33b9))
- *(bash)* Halt stop and uninstall when cluster state can't be read ([62c14ad](https://github.com/DragonBishop/data_science_cluster/commit/62c14ad88ac55b2c5ca82a7482df74e2d713f77e))
- *(tekton)* Run core-test's openssl steps on the PostGIS image ([1384f92](https://github.com/DragonBishop/data_science_cluster/commit/1384f92725c8c7e53fab2ee37427eb8e7d57f673))
- *(k3s)* Allow signals between stacked AppArmor container labels ([87a96f2](https://github.com/DragonBishop/data_science_cluster/commit/87a96f24c01e00ff031c06fce51e5b4277158e3f))
- *(firewall)* Read firewalld state with sudo ([a377a59](https://github.com/DragonBishop/data_science_cluster/commit/a377a59725e1f6a39644f922eb112b4c6e7c8a95))
- *(k3s)* Leave Gateway API CRDs to Flux ([ddad701](https://github.com/DragonBishop/data_science_cluster/commit/ddad701304e19ab5688795b7c0b8beaacdc76abd))
- *(openbao)* Report generated credentials when provisioning fails ([526caa7](https://github.com/DragonBishop/data_science_cluster/commit/526caa7406e52aa08c7b41094c6e722d86aaea60))
- *(tekton)* Make the spire, login and fetch-source Tasks fail correctly ([4c98150](https://github.com/DragonBishop/data_science_cluster/commit/4c9815090edf5cf1b5779fb2931920cfc6352c32))
- Raise the SPIRE agent memory limit and Hubble flow buffer, and admit instance status checks ([f3cbbb2](https://github.com/DragonBishop/data_science_cluster/commit/f3cbbb230acdc6adefa35457ff57a2ad738a0bff))
- *(flux)* Correct drift in every HelmRelease ([44afcec](https://github.com/DragonBishop/data_science_cluster/commit/44afcec6cd88b0c33089a5685fc1749fbfb3fe4e))
- *(databases)* Reject PostgreSQL connections without TLS ([cc044e8](https://github.com/DragonBishop/data_science_cluster/commit/cc044e885dc89dca18fab627e18cc6bae13177b0))
- Harden bootstrap workloads and complete TektonConfig ([89f4b4a](https://github.com/DragonBishop/data_science_cluster/commit/89f4b4ad7ae6a9fc2caa1532b24a9f4e74a71ef6))
- *(start-cluster)* Point a missing Cilium at just bootstrap --tags cilium ([4c14750](https://github.com/DragonBishop/data_science_cluster/commit/4c14750d244bad92366df24193590e6e7bd0018a))
- *(preflight)* Match INSTALLATION.md and check the Flux CLI against gotk-components ([ea1a074](https://github.com/DragonBishop/data_science_cluster/commit/ea1a0741983df677cc54091396111f3dd65ee504))
- *(openbao)* Constrain the local CA to OpenBao server names ([5db7186](https://github.com/DragonBishop/data_science_cluster/commit/5db7186821dd5165245ca5d59707c8d786eebc1f))
- *(pki)* Allow Hubble UI client certificates ([4bff6c0](https://github.com/DragonBishop/data_science_cluster/commit/4bff6c0160a4918f664854349d6f3c6a774f4d84))
- *(ci)* Run Tekton integration tests after cluster bootstrap ([306470e](https://github.com/DragonBishop/data_science_cluster/commit/306470e9a8d43bbc6148edbb6cdf9c0fe895fcb4))

### 📚 Documentation

- Document OpenBao and External Secrets Operator ([207f441](https://github.com/DragonBishop/data_science_cluster/commit/207f4413a6d0f3de21bfbc7e18955373724bb8ae))
- *(tekton)* Describe the Tekton Results database ([32505a3](https://github.com/DragonBishop/data_science_cluster/commit/32505a330af036abca6d7d7ad3f981a2edf7eed5))
- Describe the cluster-config patch files, group_vars/all/ and Galaxy collections ([c7da54e](https://github.com/DragonBishop/data_science_cluster/commit/c7da54e62e506c62ed4ed67c75a3849da8c0aa52))
- Bring the README tree and file descriptions up to date ([8b14b3f](https://github.com/DragonBishop/data_science_cluster/commit/8b14b3fae295b22c1f5f2d1747653b8118eca0f0))
- Move the docs into docs/ and update them for 2.0 ([ab4119b](https://github.com/DragonBishop/data_science_cluster/commit/ab4119ba2648dcaacc164986b80e7210e5e721f7))
- *(ansible)* Ready the collection for Galaxy ([61fe29d](https://github.com/DragonBishop/data_science_cluster/commit/61fe29d099131fa9060e1573765223cbfc0997dc))
- *(cilium)* Document the baseline and one policy per namespace ([68197fc](https://github.com/DragonBishop/data_science_cluster/commit/68197fc47793b21f97d805f299c71cda3124b4d9))
- *(readme)* Rewrite and restructure README.md for clarity and organization ([f1faa38](https://github.com/DragonBishop/data_science_cluster/commit/f1faa38d0b55c6b4fee3993cb6e20d891d96f748))
- *(backups-restore)* Split off documentation for backups and restoration process ([d4e504b](https://github.com/DragonBishop/data_science_cluster/commit/d4e504b73e38c3ce3473d7b691447dbb1c929ef1))
- *(installation)* Update installation guide to match recent repo updates, split verification off into separate doc. ([776f2d6](https://github.com/DragonBishop/data_science_cluster/commit/776f2d677d60c51858d3ccacb41a401d54761810))
- *(troubleshooting)* Update external source policy references to reflect flux-system changes and clarify TLS mismatch resolution steps ([a4ac61d](https://github.com/DragonBishop/data_science_cluster/commit/a4ac61d77f5b2a84cc3d3978793b8b6c7d53fcc0))
- *(repository-structure)* Update file descriptions and repository tree. ([01175e4](https://github.com/DragonBishop/data_science_cluster/commit/01175e4847a2a4c635665b979795bc47260d262f))
- *(operations)* Split off comprehensive operations guide for cluster management ([ab3a7e1](https://github.com/DragonBishop/data_science_cluster/commit/ab3a7e1b99cbd4002f5d0f7de3efa20478e376f3))
- Naming conventions and the new policy, file and namespace layout ([6cfca3f](https://github.com/DragonBishop/data_science_cluster/commit/6cfca3f368158eee56226adc6ad6c09c18b67adb))
- Document the trust-base-first bootstrap and rotate-credentials in place of ESO ([df7a1d9](https://github.com/DragonBishop/data_science_cluster/commit/df7a1d9f1ff833a69aa92ed32cd278d5a971a7ad))
- Document the in-agent Hubble CLI, preflight's install commands and GitHub App setup ([ededece](https://github.com/DragonBishop/data_science_cluster/commit/ededeced3780a9451b867715363d816ce5260122))
- Describe login delivery through the Secrets Store CSI driver ([266109c](https://github.com/DragonBishop/data_science_cluster/commit/266109cb42b5d7f6d8054b9fdd3c5e58d48e1fd4))
- *(policy)* Clarify security rules and certificate ownership ([7dd7bfb](https://github.com/DragonBishop/data_science_cluster/commit/7dd7bfbe8ff24ec5e7f282b96ec58cf21fac5121))
- Describe the database Kustomizations and reinstall continuity ([13c5358](https://github.com/DragonBishop/data_science_cluster/commit/13c5358393a91d66695695471ec2346f65c29dfa))
- *(openbao)* Document external credential custody and recovery ([5b2cc11](https://github.com/DragonBishop/data_science_cluster/commit/5b2cc1184c7b33b960ea4af9cd3c266b72fc484c))
- Correct stale descriptions and rewrite prose for readability ([79767f9](https://github.com/DragonBishop/data_science_cluster/commit/79767f9d5862ccad97767b3ad3d8020b8d7c53dd))
- *(openbao)* Remove the retired GPG recovery-key backup ([2b64c54](https://github.com/DragonBishop/data_science_cluster/commit/2b64c548aa5f8b056d77c40585afebde622fdec0))
- Describe core-test's checks, Pipeline access and PostgreSQL's TLS requirement ([834d1fd](https://github.com/DragonBishop/data_science_cluster/commit/834d1fd32716cb62ae856b3da2a57b6d4b3777c0))
- Describe pull-request runs, code-quality, client-login and the Ansible core-test step ([651335b](https://github.com/DragonBishop/data_science_cluster/commit/651335bb6ec1e5e705aaa3fb6a89d41f16e15f2a))
- *(readme)* Rewrite architecture overview for current stack ([1fc0329](https://github.com/DragonBishop/data_science_cluster/commit/1fc03298adaa2c3bd23e42db42137c27ccbaefc4))
- *(installation)* Update for Zot, Alloy, Tetragon and desktop trust prompt ([3cd7bbf](https://github.com/DragonBishop/data_science_cluster/commit/3cd7bbf2d50d43f2172dad3afbd699ef9eab9797))
- Update operations, troubleshooting, verification and network policy ([5fdec89](https://github.com/DragonBishop/data_science_cluster/commit/5fdec897395df9e9b87735a29f69d90ea7c9a085))
- *(accesspolicy)* Conciseness pass and backups accuracy fix ([566d06f](https://github.com/DragonBishop/data_science_cluster/commit/566d06f8d3a5385dfef406dc5ef82498d93d0d24))
- *(repository-structure)* Add subsections and trim file descriptions ([937c721](https://github.com/DragonBishop/data_science_cluster/commit/937c721f56ff733dfe0e99b9c7b35f0dc58d61ea))

### ♻️ Refactor

- *(cluster-config)* Split the ConfigMap into one patch file per kind of value ([1e0a89b](https://github.com/DragonBishop/data_science_cluster/commit/1e0a89b7defc6e1aa0961b8e1ea45ad064316837))
- *(ansible)* Build cluster_config from the patch files listed in kustomization.yaml ([b03f4bf](https://github.com/DragonBishop/data_science_cluster/commit/b03f4bf128f99733a91af83a58174def3643972b))
- *(ansible)* Split each role's tasks into named task files ([ebefa04](https://github.com/DragonBishop/data_science_cluster/commit/ebefa04f7f410111324b545299b25f49a67e92d1))
- *(ansible)* Move the roles into the collection data_science.cluster ([2c02fef](https://github.com/DragonBishop/data_science_cluster/commit/2c02fef4a87657037dce331ca1909204fc171260))
- *(ansible)* Rename the collection to dragonbishop.cluster ([f27d23e](https://github.com/DragonBishop/data_science_cluster/commit/f27d23e530f99345ef26136695a74ee701c17a02))
- *(ansible)* Move the playbook, its variables and the full-playbook scenario into the collection ([419a763](https://github.com/DragonBishop/data_science_cluster/commit/419a76352eb6e112997372eb6d880006a24a3ed5))
- *(cilium)* Name each policy after its workload ([4f14999](https://github.com/DragonBishop/data_science_cluster/commit/4f149993b07688587c99b07b5445427c9d5e8de6))
- *(just)* Open db-connect through kubectl cnpg psql ([c3aff4b](https://github.com/DragonBishop/data_science_cluster/commit/c3aff4b8ab5cb2b102b6a4c7d7934aa930cfb2f6))
- Standardize PostgreSQL names and reorganize Tekton resources ([d2f9ba0](https://github.com/DragonBishop/data_science_cluster/commit/d2f9ba09ecb85439123d637af22bb736fa5c98ac))
- *(cluster-config)* Drop GATEWAY_API_VERSION ([123769f](https://github.com/DragonBishop/data_science_cluster/commit/123769f967d3ff3b2fdc007c051469fc38dd2b1d))
- *(flux)* One policy file per namespace and role-based file names ([45ce97b](https://github.com/DragonBishop/data_science_cluster/commit/45ce97b1663960444ae08d1a17c33a7c12791f6d))
- *(tekton)* Split Tekton into the tekton, tekton-triggers and tekton-pipelines namespaces ([15cf071](https://github.com/DragonBishop/data_science_cluster/commit/15cf071a7f10b4cbd03e34964239a018a72a3568))
- *(seaweedfs)* Move SeaweedFS into its own namespace with its own OpenBao login ([12e3042](https://github.com/DragonBishop/data_science_cluster/commit/12e3042d34006f45656e8b4a5f8dbb7baa7f7282))
- *(eso)* Refresh the Tekton Results database login daily and drop the app login ([54d958f](https://github.com/DragonBishop/data_science_cluster/commit/54d958f73a9d81cb718f92cce4a39fe2166d8998))
- *(ansible)* Substitute values with flux envsubst and parse OpenBao output once ([18a4471](https://github.com/DragonBishop/data_science_cluster/commit/18a447193e25f5be727041888bfb78a467c21371))
- *(hubble)* Run the Hubble CLI inside the Cilium agent ([f5fe5d8](https://github.com/DragonBishop/data_science_cluster/commit/f5fe5d87d9e1c2ccbfb04049a11e12bfcfeee0ef))
- *(tests)* Simplify cluster integration verification ([8a7a8cc](https://github.com/DragonBishop/data_science_cluster/commit/8a7a8cc822dcf1c8b68a1099902fd34a997d97c8))
- *(tekton)* Remove Results and complete OpenBao snapshot configuration ([f3263c3](https://github.com/DragonBishop/data_science_cluster/commit/f3263c3aa88bb75a9f909b46a9a9c6489fa5da44))
- *(openbao)* Remove GPG keyfiles from bootstrap ([7c61184](https://github.com/DragonBishop/data_science_cluster/commit/7c611845420b4a84918a97cb949e63956b743f3b))
- *(tekton)* Read cluster state through the view ClusterRole ([2433c07](https://github.com/DragonBishop/data_science_cluster/commit/2433c07cc49799b8e448389c1391fb473dfac756))
- Remove core-test's SPIFFE login identity ([0fa1707](https://github.com/DragonBishop/data_science_cluster/commit/0fa170723629f8fbd8761539966e801cb55011c2))
- [**breaking**] Split Cilium, the Gateway, OpenBao, SPIRE and Tekton into per-role folders and Kustomizations ([902d82b](https://github.com/DragonBishop/data_science_cluster/commit/902d82b84b9cdf80d4fccd5a880efaaa99992061))
- *(flux)* Remove healthChecks from Kustomizations that wait ([b52504c](https://github.com/DragonBishop/data_science_cluster/commit/b52504c52926d14ef9685bca37aebff7a8ac571f))
- *(openbao)* [**breaking**] Rename the database role postgres-app-role to ds-app-role ([922e020](https://github.com/DragonBishop/data_science_cluster/commit/922e0201bda3952f8589bfc77237920985f39c59))

### 🧪 Testing

- *(opentofu)* Add mocked plan tests for terraform/openbao ([dd32c2c](https://github.com/DragonBishop/data_science_cluster/commit/dd32c2cf6c9248cd9d56fc2c85ab4f32ddbd1fd9))
- *(molecule)* Check cluster-config drift on the live full-playbook install ([96fa5a0](https://github.com/DragonBishop/data_science_cluster/commit/96fa5a024abd8ce6479904425e05e51056a5da68))
- *(molecule)* Template the trust base charts and check SPIRE's CA and Flux adoption ([e382d2c](https://github.com/DragonBishop/data_science_cluster/commit/e382d2c5ff5292070c80adc4a7a41035c8639eb0))
- *(opentofu)* Check the cert auth roles and the SPIRE server role ([78e57f7](https://github.com/DragonBishop/data_science_cluster/commit/78e57f7818275d152a7bdcafb0fcf205b9fe5d15))
- Cache rendered manifests and parametrize the policy facts ([3d32cba](https://github.com/DragonBishop/data_science_cluster/commit/3d32cbaa30e40f8c9d283c93ae272dcbeeffeec5))
- *(metrics)* Verify Prometheus scrapes and Tekton telemetry ([833c537](https://github.com/DragonBishop/data_science_cluster/commit/833c537d93cea962981fe799ac127abce5402051))
- *(gateway)* [**breaking**] Verify Grafana HTTPS routing in core-test ([d688963](https://github.com/DragonBishop/data_science_cluster/commit/d688963d8eadad35adf5c3ed8cf85ef503e6ac57))
- *(observability)* Verify log delivery through Loki ([dcd42f8](https://github.com/DragonBishop/data_science_cluster/commit/dcd42f886eb2ef515f70626b30e2cfdbdbd85ac9))
- Drop redundant manifest and release checks ([fc73056](https://github.com/DragonBishop/data_science_cluster/commit/fc7305663f04ae71405899c70a77d02a97d1fe0f))
- *(core-test)* Add Zot integration task ([a00712c](https://github.com/DragonBishop/data_science_cluster/commit/a00712cd2ff15cb48a448c2cebe0ccb8740ff5af))

### ⚙️ Miscellaneous Tasks

- *(flux)* Pin flux-system to the openbao branch to test the cluster rollout ([7d984e9](https://github.com/DragonBishop/data_science_cluster/commit/7d984e96bf6f1ecbbd3beab297e5135169af5077))
- *(tekton)* Remove Tekton Chains ([f89f548](https://github.com/DragonBishop/data_science_cluster/commit/f89f5485a01462ac5c86bb59aa297e46b49e3c86))
- *(molecule)* Start Molecule testing of the bootstrap playbook ([47b4a4b](https://github.com/DragonBishop/data_science_cluster/commit/47b4a4b2242431e1678851c231e47551f1e9ee4a))
- *(tests)* Check cluster-config drift by running flux build and Ansible instead of parsing files ([2f697b9](https://github.com/DragonBishop/data_science_cluster/commit/2f697b906fdce738d62cf55d4c6d59bfddfe21b5))
- *(molecule)* Run role scenarios against one shared podman container ([66e3236](https://github.com/DragonBishop/data_science_cluster/commit/66e32367074815aa887afb2c8eadce0091c823c1))
- *(molecule)* Run the bootstrap playbook as the default scenario ([61f1052](https://github.com/DragonBishop/data_science_cluster/commit/61f10527f326d7ecad7cc899ff7d10cdc47d31b2))
- *(ansible)* Take collections from the ansible package and lint from the project ([c72ceed](https://github.com/DragonBishop/data_science_cluster/commit/c72ceedee65cdb25d023ecec95a46514bbcd712c))
- *(molecule)* Add unit-k3s-config, the first role unit scenario ([3c8894a](https://github.com/DragonBishop/data_science_cluster/commit/3c8894ad3cc33fa9db5ab25849a581e5160fa07b))
- *(molecule)* Add unit-k3s-stale-cilium-dir ([4a4509b](https://github.com/DragonBishop/data_science_cluster/commit/4a4509bf5b3587533ca5737bcb971ca101f41c7f))
- *(molecule)* Add unit-openbao-keyfile ([30018b5](https://github.com/DragonBishop/data_science_cluster/commit/30018b59662226fe9037b1c1171c21525dfc5391))
- *(molecule)* Add unit-openbao-no-passphrase ([c63540c](https://github.com/DragonBishop/data_science_cluster/commit/c63540cdebde2523d70035ddf0fc6a1f06df6f93))
- *(molecule)* Add unit-k3s-stale-cilium-interface ([efe08ea](https://github.com/DragonBishop/data_science_cluster/commit/efe08ea2122aacb629411804ca4ea3939b9cbe4a))
- *(molecule)* Add unit-opentofu ([4da5306](https://github.com/DragonBishop/data_science_cluster/commit/4da53060d39318f62ae4ec3dc7ea40a30ab2e380))
- Run ansible-lint and the Molecule unit scenarios on pull requests ([60f1cd5](https://github.com/DragonBishop/data_science_cluster/commit/60f1cd507241054ab34477e580583e68cf932d52))
- *(e2e)* Bootstrap a cluster from the integration scenario on pull requests ([ce9977b](https://github.com/DragonBishop/data_science_cluster/commit/ce9977bff2110a5cb04b9807f3f7e6721d9aab05))
- *(release)* Keep the ansible collection version in step with the cluster ([91cb374](https://github.com/DragonBishop/data_science_cluster/commit/91cb374fb5e5764884cf1a769202031f2d9f7547))
- *(flux)* Upgrade the controllers to v2.9.6 ([1d3a98f](https://github.com/DragonBishop/data_science_cluster/commit/1d3a98f0f8d53c40298a3e06b0b3f881555ccdfd))
- *(devcontainer)* List only installed extensions ([6f5f892](https://github.com/DragonBishop/data_science_cluster/commit/6f5f8929b92439915f4c45d610811f15df312e6c))
- Update copier template to v2.0.0 ([0cfdef6](https://github.com/DragonBishop/data_science_cluster/commit/0cfdef6b679053e47b03ea82b6b42ba017cf3ae6))
- Sync copier template to rebuilt v2.0.0 ([d4b1250](https://github.com/DragonBishop/data_science_cluster/commit/d4b1250e0db67901144405197836cbf7db17619b))
- Skip tests and e2e on release-only PRs ([3d89724](https://github.com/DragonBishop/data_science_cluster/commit/3d897249c5d4a5416a5530d27db042e91400fd30))
- Pin every GitHub Action to a commit SHA ([4ddbe44](https://github.com/DragonBishop/data_science_cluster/commit/4ddbe44c4f458c1ffcce7a5a3a53dbee74adeff6))
- Gate e2e on cluster changes so bootstrap can be required ([c1d46d7](https://github.com/DragonBishop/data_science_cluster/commit/c1d46d7577fc7fcc28e2e1f0edd3479754c8b36c))
- *(renovate)* Track cluster-config versions ([23e18f4](https://github.com/DragonBishop/data_science_cluster/commit/23e18f47eec1bd820b72a3d13246e78ee4aafddc))
- *(renovate)* Record the copier template's full git URL ([7da299d](https://github.com/DragonBishop/data_science_cluster/commit/7da299d64d1f20c3f90c4015497fb49344afe9b9))
- Update copier template to v2.1.0 ([0d30eb7](https://github.com/DragonBishop/data_science_cluster/commit/0d30eb7ccd0b19b046cec35bb6b795097876918e))
- Remove gateway_api_version from cluster_config ([f6ca396](https://github.com/DragonBishop/data_science_cluster/commit/f6ca3964e003a87d8b78a21ac4a0d03350cdbd69))
- *(opentofu)* Update the host version to 1.13.1 ([2c784f4](https://github.com/DragonBishop/data_science_cluster/commit/2c784f43fa437c7f841892df07c0e9875b57a8d0))
- *(release)* Generate the collection's CHANGELOG.md with git-cliff ([c06b143](https://github.com/DragonBishop/data_science_cluster/commit/c06b143015e51d17e60357f00f4c40401db6b350))
- *(tekton)* Drop the network-checks Pipeline scaffold ([abd0b91](https://github.com/DragonBishop/data_science_cluster/commit/abd0b9182b1318e925e67494244715d754aa12e9))
- *(uv)* Add a notebook dependency group for the Jupyter kernel ([29aaeba](https://github.com/DragonBishop/data_science_cluster/commit/29aaebaaf79d3b9a679e56be478ac670af4b3ca7))
- *(git-cliff)* Link commit hashes and versions in changelogs ([6000cbd](https://github.com/DragonBishop/data_science_cluster/commit/6000cbdd4aedb566103e2fb049fe9cebcb179c2f))
- *(bash)* Run the host scripts with env bash ([d77f268](https://github.com/DragonBishop/data_science_cluster/commit/d77f2685ac308e9b2815cbc4cbfa6edb3fd9958b))
- *(flux)* Upgrade Flux from v2.9.6 to v2.10.0 ([9b7f95a](https://github.com/DragonBishop/data_science_cluster/commit/9b7f95a5f955779d61fa4b01c08056578610c846))
- *(renovate)* Update README versions alongside their cluster-config pins (#72) ([ec4dcb2](https://github.com/DragonBishop/data_science_cluster/commit/ec4dcb25f1f0d24e81f1f5a86293ca8dcdf7e230))
- *(e2e)* Bootstrap on bare Ubuntu and Fedora VMs ([c2e5ace](https://github.com/DragonBishop/data_science_cluster/commit/c2e5ace1ed8db52e9170df1374af2b3e8c53934e))
- Install the Flux CLI version gotk-components pins ([e7da60c](https://github.com/DragonBishop/data_science_cluster/commit/e7da60ca221626096233193241ec1d0ddb75496f))
- *(postgres)* Remove the Tekton Results database and role tombstones ([5042415](https://github.com/DragonBishop/data_science_cluster/commit/5042415fec199972ed34f1dabd3313ae8e87c026))
- Drop persisted checkout credentials and scope the release token ([6682206](https://github.com/DragonBishop/data_science_cluster/commit/668220633a8542e964a0b7171bf43580b31732eb))
- Remove the coverage tooling and the unused SPIRE agent pin ([f59ee08](https://github.com/DragonBishop/data_science_cluster/commit/f59ee08e9cc4ec8f6c9a297e4a3207e6db3364ed))
- Move standalone checks from Tekton to GitHub Actions ([a10560b](https://github.com/DragonBishop/data_science_cluster/commit/a10560bc35f22b33229e3dfb6beeda3b80b0f52a))
- Run Tekton checks after cluster bootstrap ([f1c5b8c](https://github.com/DragonBishop/data_science_cluster/commit/f1c5b8cd5154bdd240c0bdeb88fc6aa5c4519c62))
- *(renovate)* Track workflow and cluster pins ([3ade879](https://github.com/DragonBishop/data_science_cluster/commit/3ade879f2d582bc7d2a2728508b77353b335eb75))
- Clarify OpenBao and cluster config comments ([3ed3eda](https://github.com/DragonBishop/data_science_cluster/commit/3ed3edaeb10e5b7be54a97280c14d403a3be3e8a))
- *(postgres)* Remove the legacy core_test role cleanup ([dcc7f02](https://github.com/DragonBishop/data_science_cluster/commit/dcc7f022bd1b30b92f67570eb4df305d7a794b2e))
- Update copier template version to v2.3.1 ([aace9db](https://github.com/DragonBishop/data_science_cluster/commit/aace9db7d8f52ad4c5cfeab1240fc31a46ce9d16))

### ◀️ Revert

- *(flux)* Unpin flux-system from the openbao branch ([14b22f9](https://github.com/DragonBishop/data_science_cluster/commit/14b22f99221e80a4b250612a73f11f8e5c4c8f1a))

## [1.2.0](https://github.com/DragonBishop/data_science_cluster/compare/v1.1.0...v1.2.0) - 2026-10-01

### 🚀 Features

- Add Tekton operator configuration and resource definitions ([5d582e9](https://github.com/DragonBishop/data_science_cluster/commit/5d582e9541bf05975cbcee1ac3e3317f1340c52d))
- Update egress rules in CiliumNetworkPolicy for improved FQDN matching ([998cd6a](https://github.com/DragonBishop/data_science_cluster/commit/998cd6a437be85edfeaa867bab5d1c9de6701bd4))
- Add TektonConfig with Pipelines, Triggers, and Chains ([0ec16b8](https://github.com/DragonBishop/data_science_cluster/commit/0ec16b8643bdee5425a5c92708aa5104b7c4449f))
- Sign Tekton Chains artifacts with Vault Transit ([fa071c3](https://github.com/DragonBishop/data_science_cluster/commit/fa071c30088908ee87f311a5ef42b365f82e89d1))
- Add tests for Flux-substituted manifests and cluster-config validation ([e0492d0](https://github.com/DragonBishop/data_science_cluster/commit/e0492d06d98c6b276fac4b4150c035a0c8f6ea53))

### ♻️ Refactor

- Centralize secret prompts in vars_prompt, allow seaweedfs.github.io egress ([7ef5bd2](https://github.com/DragonBishop/data_science_cluster/commit/7ef5bd2536d9400a7ccf28faa31a1b3389720953))
- Move environment-specific values into cluster-config ([fdf9304](https://github.com/DragonBishop/data_science_cluster/commit/fdf930413b19522742f0b7d9e810aceca4a9db4a))

### ⚙️ Miscellaneous Tasks

- Rename package to pgiscluster and prune unused dependencies ([10578fd](https://github.com/DragonBishop/data_science_cluster/commit/10578fde3412c148ed19fe7408cd43d5228afbee))
- Remove unused modules and update test descriptions ([4705c0c](https://github.com/DragonBishop/data_science_cluster/commit/4705c0c5bf5b316e0e977a8781649e8e9c3ddb03))
- Update project configuration and dependencies for data_science_cluster ([9ddfb3c](https://github.com/DragonBishop/data_science_cluster/commit/9ddfb3cbb7980b5f329dde8d9f2d03538988f604))
- Bump cluster resource versions, use GitHub App token for release workflow ([c568b83](https://github.com/DragonBishop/data_science_cluster/commit/c568b832fd1f25bf8e6ef813cf327214cc7f04bb))
- Sync project metadata and tooling with copier template ([0370335](https://github.com/DragonBishop/data_science_cluster/commit/03703350b0f7ad74bb5c8d279b8cb239462be1e8))
- Adopt copier template v1.7.0 and generate changelog in release PR ([6b695ba](https://github.com/DragonBishop/data_science_cluster/commit/6b695badc2de02e0c4881265087bf6e5e8d2936c))
- Update Copier version to v1.7.2 ([8160da7](https://github.com/DragonBishop/data_science_cluster/commit/8160da7d14940ba5ce0837d6deb7efdf1e82be59))

## [1.1.0](https://github.com/DragonBishop/data_science_cluster/compare/v1.0.1...v1.1.0) - 2026-09-07

### 🚀 Features

- Add GitHub workflows for linting, testing, and release management ([7028e15](https://github.com/DragonBishop/data_science_cluster/commit/7028e1591f1aafef5ec8266684e229af62a4b9e9))
- Implement k3s Data Science Cluster provisioning and update Flux tasks for GitHub App integration ([b5f39b9](https://github.com/DragonBishop/data_science_cluster/commit/b5f39b9b7d17eb8a2ca390f4f8a27a27e834dabd))
- *(uninstall)* Add 'just uninstall' command and script to tear down k3s and clear local state ([de6c423](https://github.com/DragonBishop/data_science_cluster/commit/de6c4233d918c0addcc70fa09cd6bd7310a056ef))

### 🐛 Bug Fixes

- *(ansible)* Migrate ansible_env to ansible_facts, pause on vault secrets, drop flux wait conditions ([0b4db0e](https://github.com/DragonBishop/data_science_cluster/commit/0b4db0eb1b7b0dccf5cde13eeed700b883a62b9d))
- *(ansible)* Update KUBECONFIG default path to use ansible_facts for consistency ([cef26d5](https://github.com/DragonBishop/data_science_cluster/commit/cef26d575898787ffb4fe1425d317e18a2863bfa))
- *(bootstrap)* Make one-command cluster bootstrap reliable ([370cde9](https://github.com/DragonBishop/data_science_cluster/commit/370cde91a15dc62eeb9064fda1f2d54d91aecacc))

### 📚 Documentation

- Update the GitHub authentication instructions, add a GitHub App preflight check ([523caf3](https://github.com/DragonBishop/data_science_cluster/commit/523caf31175b9f435420ce6eb54cde18963cbf3a))

## [1.0.1](https://github.com/DragonBishop/data_science_cluster/compare/v1.0.0...v1.0.1) - 2026-08-31

### ⚙️ Miscellaneous Tasks

- Use dedicated PAT for release-please instead of repo Actions permission ([a2839a3](https://github.com/DragonBishop/data_science_cluster/commit/a2839a32b7fe236c9ce956092428af5e1a37fc91))

## [1.0.0](https://github.com/DragonBishop/data_science_cluster/compare/v0.6.0...v1.0.0) - 2026-08-31

### 🚀 Features

- Add jsonpatch and kubernetes dependencies and their preflight checks ([58876ab](https://github.com/DragonBishop/data_science_cluster/commit/58876ab5cfe281d5ced8a44439e9c1173f583afc))
- *(ansible)* Add k3s installation tasks to the k3s role ([7173d93](https://github.com/DragonBishop/data_science_cluster/commit/7173d93f1be74cd6d29f8072714d2fb59a7334af))
- Implement firewall setup script for Kubernetes and Cilium ([5173724](https://github.com/DragonBishop/data_science_cluster/commit/5173724ac3c02b20c379b5e61c45bb1a04abc2d3))
- Update firewall configuration and apply Cilium network policies ([7cecc7a](https://github.com/DragonBishop/data_science_cluster/commit/7cecc7a8337f839b32ef981d5cac047c3ff9b08c))
- Add release-please workflow and configuration files ([a95e17a](https://github.com/DragonBishop/data_science_cluster/commit/a95e17a292a2bb6ff23b585bc4f05081108d280a))

### ⚙️ Miscellaneous Tasks

- *(flux)* Upgrade Flux to v2.9.4 ([346d36f](https://github.com/DragonBishop/data_science_cluster/commit/346d36f3af0927008c1d4168d829d466244cd7d4))

## [0.6.0](https://github.com/DragonBishop/data_science_cluster/compare/v0.5.0...v0.6.0) - 2026-08-30

### 🚀 Features

- Add bootstrap scripts for cluster and Transit Vault setup ([ad10f19](https://github.com/DragonBishop/data_science_cluster/commit/ad10f19790c0f4eaec7ce8bc565b791bef8088ff))
- Improve firewall and Vault handling in the bootstrap scripts, remove the notebooks ([e6a4024](https://github.com/DragonBishop/data_science_cluster/commit/e6a4024c70a42b702d4fb9a2f715689e290851ea))
- Improve firewall and Vault handling in the bootstrap scripts ([9f82263](https://github.com/DragonBishop/data_science_cluster/commit/9f8226353d849d378c63f6fd8524f96caa06303e))
- Add preflight readiness checks for host setup ([0683694](https://github.com/DragonBishop/data_science_cluster/commit/06836942b2a067811211c3a64c7ff23d39260894))
- Add initial Ansible configuration and playbook for k3s cluster provisioning, update and regroup python dependencies ([e60bacd](https://github.com/DragonBishop/data_science_cluster/commit/e60bacd65a59addc952a5adeb7f9968288122238))
- Update Ansible tasks for Vault installation and configuration, including TLS setup and repository adjustments ([9916f92](https://github.com/DragonBishop/data_science_cluster/commit/9916f92371f288ff1214554d8527e397554c2ca8))
- Add Ansible tasks for k3s installation and configuration ([05e7809](https://github.com/DragonBishop/data_science_cluster/commit/05e7809ff0aeccb8213a43adc4a34770bf66d39f))
- Update configuration files to use environment variables for resource sizing and versions ([0a32140](https://github.com/DragonBishop/data_science_cluster/commit/0a32140731ad5b908f25a2742d4712ef70b68e34))
- Add configuration files for cluster settings and resource sizing, including k3s installation tasks ([ba39421](https://github.com/DragonBishop/data_science_cluster/commit/ba39421f48c6ad04509fb289d1fc5cb49347c84a))
- Update installation instructions and scripts to include envsubst for Cilium configuration ([ec8a1bf](https://github.com/DragonBishop/data_science_cluster/commit/ec8a1bf1cfdfa44e95499f407dd9c05ff74ecd59))
- Update Flux role to bootstrap GitHub repository and reconcile vault kustomization ([7788158](https://github.com/DragonBishop/data_science_cluster/commit/778815863ac55790738ae5f083c9beb768045b06))
- Add Ansible configuration and roles for Vault and k3s integration, including secret management and troubleshooting updates ([f814d81](https://github.com/DragonBishop/data_science_cluster/commit/f814d81f966ae664d40dc7c75f07f77604870e27))
- Update devcontainer and preflight scripts with environment configuration and tooling checks ([c7a71de](https://github.com/DragonBishop/data_science_cluster/commit/c7a71de97272ab90fa3bc80a79698d8bbae01386))
- Enhance preflight checks and improve cluster startup scripts for better error handling and pod readiness ([e3c013e](https://github.com/DragonBishop/data_science_cluster/commit/e3c013eaa8005a6db780a034559d09ffeda558b0))
- Update Cilium Helm values substitution method and enhance preflight checks; remove deprecated bootstrap script ([4e4805b](https://github.com/DragonBishop/data_science_cluster/commit/4e4805ba2fb2adff97dcda899d9d5e2206539a39))

### 📚 Documentation

- Refactor setup and troubleshooting guides, fix rumdl config ([b0ff484](https://github.com/DragonBishop/data_science_cluster/commit/b0ff484264ddc78fd6ff8838e9229ed50531154f))
- Enhance README for clarity and detail on cluster architecture and components ([9099088](https://github.com/DragonBishop/data_science_cluster/commit/90990885b52fe274e2e5450a8c9e2cc234191aff))

### ♻️ Refactor

- Give cluster-config its own Flux Kustomization and update the install scripts ([3b913d8](https://github.com/DragonBishop/data_science_cluster/commit/3b913d8058c1d2f7e7073f1009768332c079b3ea))
- *(vault)* Consolidate Vault deployment and initialization into the bootstrap ([07288c7](https://github.com/DragonBishop/data_science_cluster/commit/07288c7d98f119ec1ee1320844c5d361fcaea14f))
- Clean up comments and improve variable descriptions in Terraform configurations ([a0e571c](https://github.com/DragonBishop/data_science_cluster/commit/a0e571c3a8719d34be15a706149fa22947988ada))
- Rework the start and stop cluster scripts for k3s management and backups ([2530ba0](https://github.com/DragonBishop/data_science_cluster/commit/2530ba08935cffff27537647b031210d5ebfe50f))
- Improve error handling and process management in the start and stop cluster scripts ([45f351a](https://github.com/DragonBishop/data_science_cluster/commit/45f351a179d34afb7cae21138d6937b662e008b9))

### ⚙️ Miscellaneous Tasks

- Add cluster naming support and reorganize install docs ([c34ea69](https://github.com/DragonBishop/data_science_cluster/commit/c34ea699528911bfc1d6d517bf0c9af5e99049d3))
- Restructure devcontainer setup with new host and cluster configurations ([9d1e250](https://github.com/DragonBishop/data_science_cluster/commit/9d1e250b9507c51c28412f3b4b4f7e36eca79d1b))
- Bump PostGIS, SeaweedFS, Flux, Vault, VSO, Cilium and Terraform provider versions ([d591794](https://github.com/DragonBishop/data_science_cluster/commit/d5917948c79f8fd805a7d82d6fc459508051e0a1))
- *(dev)* Reorder justfile recipes, add prek hook setup, and sync dependencies ([9812829](https://github.com/DragonBishop/data_science_cluster/commit/9812829d65d201172fb513477134e183e0591b29))
- Ignore rumdl cache and virtualenv directory variants in gitignore ([1b73cb8](https://github.com/DragonBishop/data_science_cluster/commit/1b73cb824220e7de778641a80b237267b7ef4473))
- Remove notebooks and jupyter tooling to match include_notebooks=false ([abb0dec](https://github.com/DragonBishop/data_science_cluster/commit/abb0decbf9bc52fb9a9872529725b9969f9410b6))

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
