## [3.5.0](https://github.com/DragonBishop/data_science_cluster/compare/v3.4.0...v3.5.0) - 2026-12-07

### 🐛 Bug Fixes

- *(k3s)* Preserve workstation kubeconfig metadata ([1c50538](https://github.com/DragonBishop/data_science_cluster/commit/1c5053850c8325b9011368ca73d2d908a1506fc9))

### 📚 Documentation

- *(api)* Center cluster guides on API reference ([d00bc29](https://github.com/DragonBishop/data_science_cluster/commit/d00bc299ec08f4416f1b7564d73bbae119ccba2d))

## [3.4.0](https://github.com/DragonBishop/data_science_cluster/compare/v3.3.0...v3.4.0) - 2026-12-07

### 🚀 Features

- *(k3s)* Keep names clients store in the workstation kubeconfig ([6f4d617](https://github.com/DragonBishop/data_science_cluster/commit/6f4d617d8a149d9e892b30b627ebcb65696e8b04))

### 🐛 Bug Fixes

- *(openbao)* Warn that lost seal keys and tokens lock out OpenBao ([8f9fd75](https://github.com/DragonBishop/data_science_cluster/commit/8f9fd75fb23cd4ec288d8cba20ac86e9a2ef43b2))
- *(k3s)* Give PostgreSQL time to stop at a host shutdown ([a343396](https://github.com/DragonBishop/data_science_cluster/commit/a34339603717635943dcac06013a55dda2e31e98))

### 📚 Documentation

- Describe the CNPG resources, per-OS e2e and workstation kubeconfig ([2ffd755](https://github.com/DragonBishop/data_science_cluster/commit/2ffd755427579a4f5ec1f5f6278af4d53023234a))

### 🧪 Testing

- *(molecule)* Streamline PKI rotation checks ([ab4a786](https://github.com/DragonBishop/data_science_cluster/commit/ab4a7860e02799bf8d4cddfe88370a5968089d00))

### ⚙️ Miscellaneous Tasks

- Trim comments across repository ([0866ebf](https://github.com/DragonBishop/data_science_cluster/commit/0866ebfc73fcf479d51159d9d24af738fcf1492a))

## [3.3.0](https://github.com/DragonBishop/data_science_cluster/compare/v3.2.0...v3.3.0) - 2026-12-07

### 🐛 Bug Fixes

- *(devcontainer)* Clear the image-build scan findings ([d355da3](https://github.com/DragonBishop/data_science_cluster/commit/d355da3729dca0a916b4807d27f6ecd5d7788e5f))

### 📚 Documentation

- Describe ansible-core, Python 3.15, the collection requirements and the image-build SVID name ([fda16ac](https://github.com/DragonBishop/data_science_cluster/commit/fda16ac2be5d9e822fcf1d9fb08d11beccd5da17))

## [3.2.0](https://github.com/DragonBishop/data_science_cluster/compare/v3.1.0...v3.2.0) - 2026-12-07

### ♻️ Refactor

- *(ansible)* Run the bootstrap and rotation playbooks as role lists ([fa88e0e](https://github.com/DragonBishop/data_science_cluster/commit/fa88e0ef69690602794ecee7e7c728b889339c54))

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
- *(workstation-trust)* Trust the CAs on CachyOS ([9ff60af](https://github.com/DragonBishop/data_science_cluster/commit/9ff60af3cde4054342531b8b9815741805614513))
- *(opentofu)* Own SeaweedFS's S3 admin key pair in OpenTofu ([82ddd94](https://github.com/DragonBishop/data_science_cluster/commit/82ddd94cce7c031d9828cc7f236274bc0da788ed))
- *(opentofu)* Prompt for the Grafana and SeaweedFS admin passwords ([5cec34a](https://github.com/DragonBishop/data_science_cluster/commit/5cec34a72950308c848cc738f82ba4494013931f))
- *(k3s)* Remove images unused for KUBELET_IMAGE_MAXIMUM_GC_AGE ([0c8e3fa](https://github.com/DragonBishop/data_science_cluster/commit/0c8e3fa82f500179e16aa7677d978e76f3a5ce93))
- *(devcontainer)* Start the in-cluster devcontainer on demand with a persistent workspace ([60ba4b9](https://github.com/DragonBishop/data_science_cluster/commit/60ba4b9c7650c1775714d1e33683599396baef5e))
- *(ansible)* Move the cluster onto new PKI generations with just trust-rotate ([2118eb6](https://github.com/DragonBishop/data_science_cluster/commit/2118eb6b9f586fa32ea9233a03145c990cad9f58))

### 🐛 Bug Fixes

- *(ansible)* Read OpenBao's status through kubectl exec and guard the admin login steps ([998b892](https://github.com/DragonBishop/data_science_cluster/commit/998b892c21a445c40044f0bf30de01416f16da4a))
- *(ansible)* Preserve trust generation order ([e64b5db](https://github.com/DragonBishop/data_science_cluster/commit/e64b5db6942b16c05db6ed17704857a4483cc1ce))

### 📚 Documentation

- Describe SeaweedFS all-in-one and devcontainer publishing ([c22b6f2](https://github.com/DragonBishop/data_science_cluster/commit/c22b6f27d5c32f94a721f57359fba4a7f1c27ca0))
- Describe PKI rotation through generations ([ba0fce0](https://github.com/DragonBishop/data_science_cluster/commit/ba0fce00df39afa05bbe252052cdb10249793c30))

### ♻️ Refactor

- *(openbao)* Deploy server/ and security/ from one openbao Kustomization ([28e18c3](https://github.com/DragonBishop/data_science_cluster/commit/28e18c325258f84c3213d448a6912c0f67f58895))
- *(tekton)* Run workloads in tekton-ci and the controllers and Dashboard in tekton-pipelines ([d2d8605](https://github.com/DragonBishop/data_science_cluster/commit/d2d86056a8fb588ce7da242f5ab57ec298a11ee0))
- *(openbao)* [**breaking**] Remove the Raft snapshot chain ([8f6d76d](https://github.com/DragonBishop/data_science_cluster/commit/8f6d76de5babe7928316131af19c64add8c54dbe))

### 🧪 Testing

- *(e2e)* Pass the typed admin passwords and run ZAP only on dispatch ([2c12667](https://github.com/DragonBishop/data_science_cluster/commit/2c1266702ecac1576a5b05d345edb5a7ff596870))
- *(molecule)* Rotate the PKI in the full-playbook scenario ([d9a1a8d](https://github.com/DragonBishop/data_science_cluster/commit/d9a1a8dc191db7e5a4353bd5bd7d3b0a04574dda))

### ⚙️ Miscellaneous Tasks

- *(release)* Relabel prior releases as 2.7.0 through 2.9.0 ([490727d](https://github.com/DragonBishop/data_science_cluster/commit/490727d537fb2b61f3faef408f3d4e80ad933f42))

## [2.9.0](https://github.com/DragonBishop/data_science_cluster/compare/v2.8.0...v2.9.0) - 2026-11-30

### 🚀 Features

- *(workstation-trust)* Trust the CAs on Arch ([aed6983](https://github.com/DragonBishop/data_science_cluster/commit/aed69832d554bf2c1c966840b5e6957f17fdae94))

### 🐛 Bug Fixes

- *(k3s)* Stop pods gracefully at shutdown and collect terminated pods ([20d213e](https://github.com/DragonBishop/data_science_cluster/commit/20d213edfe2b0d6586a2117075f3a3f6fcc252a7))
- *(ansible)* Run core-test only when Flux is provisioned ([938987f](https://github.com/DragonBishop/data_science_cluster/commit/938987f53165e263bfd07a59e830041895a1eaa9))
- Queue Cilium endpoint creation and mark the SeaweedFS master ready sooner ([b67f7eb](https://github.com/DragonBishop/data_science_cluster/commit/b67f7ebdc66c868dd64cacb6bc6afad1c0b371bc))

### ♻️ Refactor

- *(ansible)* Print the Grafana login only when it exists ([03bb5e8](https://github.com/DragonBishop/data_science_cluster/commit/03bb5e818ce022207b01373fe0fc2e23cbfdda2a))

## [2.8.0](https://github.com/DragonBishop/data_science_cluster/compare/v2.7.0...v2.8.0) - 2026-11-22

### 🚀 Features

- *(ansible)* Add the workstation_trust playbook ([70e5552](https://github.com/DragonBishop/data_science_cluster/commit/70e55523d2e531603173f1ad22711f91ccd51d66))

### 🐛 Bug Fixes

- *(ansible)* Print credentials at the end of every run ([d2f388e](https://github.com/DragonBishop/data_science_cluster/commit/d2f388eb1178b448ae0622c982e5f006bc0b8db6))
- *(k3s)* Raise the host's inotify limits ([ffba094](https://github.com/DragonBishop/data_science_cluster/commit/ffba094f525b3c2b0494b2a7fec4e9c7a5f934ba))

## [2.7.0](https://github.com/DragonBishop/data_science_cluster/compare/v1.2.0...v2.7.0) - 2026-11-22

### 🚀 Features

- Add CILIUM_HELM_RETRIES configuration for Helm installation retries ([0400fed](https://github.com/DragonBishop/data_science_cluster/commit/0400fed664f9cfa0ef42c6681c3f0277737e16c3))
- [**breaking**] Replace Vault with OpenBao ([f44929d](https://github.com/DragonBishop/data_science_cluster/commit/f44929df60fdcc0fb428f5bc27f710fbe64725e1))
- [**breaking**] Replace Vault Secrets Operator with External Secrets Operator ([75b4f43](https://github.com/DragonBishop/data_science_cluster/commit/75b4f432ea23d467c0b0973bac784655b56b6003))
- *(network)* [**breaking**] Apply a default-deny baseline with named additional policies ([c8d65c3](https://github.com/DragonBishop/data_science_cluster/commit/c8d65c345c88c838e17afc73ee29fe5d000e4615))
- *(ansible)* Ask for the OpenBao root token up front, only when OpenBao is already initialized ([19fe99b](https://github.com/DragonBishop/data_science_cluster/commit/19fe99b5f4c41c6f2509d9585b70fea3d89e9e4e))
- *(ansible)* Verify what terraform/openbao configured after each apply ([7739979](https://github.com/DragonBishop/data_science_cluster/commit/7739979284344bad718fca176943e56cebd51ae1))
- *(cilium)* Receivers name every caller, from their own namespace too ([e46f23e](https://github.com/DragonBishop/data_science_cluster/commit/e46f23e0b90f1178f00012de1d7270e265883e65))
- *(ansible)* Install cert-manager, trust-manager and OpenBao before Flux ([6f9bc10](https://github.com/DragonBishop/data_science_cluster/commit/6f9bc10d05baf6e2ff7a681e06b2626285c94298))
- *(spire)* Install SPIRE before Flux with its CA signed by OpenBao's root ([fd6eb75](https://github.com/DragonBishop/data_science_cluster/commit/fd6eb7522996f7dbba8a6d7147737b55609cb26c))
- *(flux)* Require SPIFFE mTLS between the Flux controllers ([03f807f](https://github.com/DragonBishop/data_science_cluster/commit/03f807f2292118ac18a42a81451c4f8b627991f3))
- *(openbao)* Replace ESO with SVID logins and a daily rotate-credentials CronJob ([4dd7114](https://github.com/DragonBishop/data_science_cluster/commit/4dd7114f902a3fc30a25feff8e49179a794fe99f))
- *(seaweedfs)* Serve HTTPS between master, filer, volume and S3 ([a3aac1e](https://github.com/DragonBishop/data_science_cluster/commit/a3aac1e63dc1e2fa8fcd6ddffaa4676e3c9491fe))
- *(openbao)* Remove the rotate-credentials CronJob ([7ec8c5e](https://github.com/DragonBishop/data_science_cluster/commit/7ec8c5ea4ab7c1a2aca1ab596b936444e4adfb9f))
- *(openbao)* Run the CSI provider and download the secrets-aws plugin ([b9b84c6](https://github.com/DragonBishop/data_science_cluster/commit/b9b84c6ebe1d373413ba0f3a2f52645cb0a77a7c))
- *(openbao)* Manage Barman's SeaweedFS key pairs and the CSI logins ([5b38c92](https://github.com/DragonBishop/data_science_cluster/commit/5b38c92d4bec1626a6b1ad90f2407b509a40ec1f))
- *(ansible)* Upgrade k3s to the pinned version and refuse downgrades ([f0bf28a](https://github.com/DragonBishop/data_science_cluster/commit/f0bf28a65b6d07ef5bbb1fc756ba524b98fa402a))
- *(postgres)* Bootstrap postgres-cluster from the backup archive ([9d823f5](https://github.com/DragonBishop/data_science_cluster/commit/9d823f54af76cfe8a18d9791eed21ff50d69fdad))
- *(openbao)* Use Raft storage, static auto-unseal and scheduled snapshots ([ca78cbc](https://github.com/DragonBishop/data_science_cluster/commit/ca78cbcab755b3e9a401515a36c5684b965377f5))
- *(cluster)* Add Postgres standby and compress base backups ([1bf8329](https://github.com/DragonBishop/data_science_cluster/commit/1bf8329ee6043b8c69ef6b409e69657e5c86e393))
- *(ansible)* End every playbook run with core-test ([794b165](https://github.com/DragonBishop/data_science_cluster/commit/794b165d608354a6036a670833f53015dad25e7b))
- *(bootstrap)* Prompt to trust the desktop and OpenBao CAs ([47bede4](https://github.com/DragonBishop/data_science_cluster/commit/47bede47cc3628299b0828d1eadac34518a81300))
- *(metrics)* Add Prometheus, Alertmanager, and Grafana ([b793cd7](https://github.com/DragonBishop/data_science_cluster/commit/b793cd7011c5fa3ea15e69c430856c252358ac46))
- *(metrics)* Serve Cilium and Hubble metrics over TLS ([a2a977e](https://github.com/DragonBishop/data_science_cluster/commit/a2a977ea43605e1e0df285fb8fff8725cf8fe261))
- *(storage)* Provision Loki’s SeaweedFS bucket and credentials ([6d51d69](https://github.com/DragonBishop/data_science_cluster/commit/6d51d69bcd40f213b5667774293e24cf5578117a))
- *(observability)* Deploy Loki ([d198fa2](https://github.com/DragonBishop/data_science_cluster/commit/d198fa2ccca951a613f69bc66f5b77a04d8a6205))
- *(observability)* Collect Kubernetes logs with Alloy ([5b1ddc1](https://github.com/DragonBishop/data_science_cluster/commit/5b1ddc1ecf39f731b553c067bf54ae13e8a6ea6a))
- *(openbao)* Provision Zot S3 access and push credentials ([3cf0f89](https://github.com/DragonBishop/data_science_cluster/commit/3cf0f8997a7242ead73cf291758ef1b6e4629c17))
- *(k3s)* Configure Zot as the cluster mirror registry ([9d27f88](https://github.com/DragonBishop/data_science_cluster/commit/9d27f88cdab3263e9b2be93e71bf75cd83e56081))

### 🐛 Bug Fixes

- *(uninstall)* Leave bpffs mounted and require a reboot before reinstalling ([79c38c5](https://github.com/DragonBishop/data_science_cluster/commit/79c38c5caa4fcd13ff61431668fd8f7f3df51e45))
- *(cilium)* Audit network policy and add LocalDirectPolicy for bao ([e2c8107](https://github.com/DragonBishop/data_science_cluster/commit/e2c8107d4ef28f39ac267ca2fc47a4e2ebb17cd7))
- *(ansible)* Prompt for the OpenBao root token when none is available ([0a74cd0](https://github.com/DragonBishop/data_science_cluster/commit/0a74cd029034c1ebd5b377d4530c0a2fe93303cb))
- *(ansible)* Stop reporting changes on every bootstrap re-run ([a5130c1](https://github.com/DragonBishop/data_science_cluster/commit/a5130c14727f9b6cd0e5d62ff3408ce0d2200344))
- *(k3s)* Give the bootstrap user write access to the kubeconfig ([a386644](https://github.com/DragonBishop/data_science_cluster/commit/a386644932c48be16972e7e0a9866da9c7bf5821))
- Update e2e workflow and sync tasks to use FLUX_GIT_BRANCH for dynamic branch handling ([be61f5e](https://github.com/DragonBishop/data_science_cluster/commit/be61f5e7b32718882543e033f075dc1830ebf0f2))
- *(ansible-lint)* Lint the collection offline from the repository root ([7f0032c](https://github.com/DragonBishop/data_science_cluster/commit/7f0032c6208659234b48b12be6082e4ed85e3ab0))
- *(cilium)* Keep the API port in cluster-default a string ([eb65380](https://github.com/DragonBishop/data_science_cluster/commit/eb65380d3cd133bbfca9f5dc5ead3693337d9cb2))
- *(ansible)* Apply the baseline network policy before the workloads installed ahead of Flux ([8649e9f](https://github.com/DragonBishop/data_science_cluster/commit/8649e9f5337ba89e93c4ff3ad615ee070a6d6c00))
- *(e2e)* Stabilize OpenBao PKI and Postgres verification ([899c44e](https://github.com/DragonBishop/data_science_cluster/commit/899c44ee8beafdef3a75a48252593d279d784931))
- *(cert-manager)* Restrict issuer token requests (#78) ([b803f60](https://github.com/DragonBishop/data_science_cluster/commit/b803f60f3c95eaa6ac88753d37215c23790eccc3))
- *(gateway)* Use cluster.internal for shared TLS ([08adafd](https://github.com/DragonBishop/data_science_cluster/commit/08adafdaa91b2f041c887a60b8a280a9e978d9ee))
- *(gateway)* Require namespace approval for routes ([ea4be1b](https://github.com/DragonBishop/data_science_cluster/commit/ea4be1ba9d53d178cd1e3e36b451046015951663))
- *(pki)* Constrain the shared certificate signing profile ([532dfbf](https://github.com/DragonBishop/data_science_cluster/commit/532dfbf649a54cac3730dc22792463e2a43d99b7))
- *(security)* Remove cached OpenBao login and consolidate access policy ([9905e7c](https://github.com/DragonBishop/data_science_cluster/commit/9905e7c406ad85619360354e3081ea01d996eff1))
- *(csi)* Use kubelet tokens for OpenBao mounts ([292b713](https://github.com/DragonBishop/data_science_cluster/commit/292b713557c1d6dab1e0bcc29117f07f843a33b9))
- *(k3s)* Allow signals between stacked AppArmor container labels ([87a96f2](https://github.com/DragonBishop/data_science_cluster/commit/87a96f24c01e00ff031c06fce51e5b4277158e3f))
- *(k3s)* Leave Gateway API CRDs to Flux ([ddad701](https://github.com/DragonBishop/data_science_cluster/commit/ddad701304e19ab5688795b7c0b8beaacdc76abd))
- *(openbao)* Report generated credentials when provisioning fails ([526caa7](https://github.com/DragonBishop/data_science_cluster/commit/526caa7406e52aa08c7b41094c6e722d86aaea60))
- *(ci)* Run Tekton integration tests after cluster bootstrap ([306470e](https://github.com/DragonBishop/data_science_cluster/commit/306470e9a8d43bbc6148edbb6cdf9c0fe895fcb4))

### 📚 Documentation

- *(ansible)* Ready the collection for Galaxy ([61fe29d](https://github.com/DragonBishop/data_science_cluster/commit/61fe29d099131fa9060e1573765223cbfc0997dc))
- Describe login delivery through the Secrets Store CSI driver ([266109c](https://github.com/DragonBishop/data_science_cluster/commit/266109cb42b5d7f6d8054b9fdd3c5e58d48e1fd4))
- *(openbao)* Document external credential custody and recovery ([5b2cc11](https://github.com/DragonBishop/data_science_cluster/commit/5b2cc1184c7b33b960ea4af9cd3c266b72fc484c))
- Correct stale descriptions and rewrite prose for readability ([79767f9](https://github.com/DragonBishop/data_science_cluster/commit/79767f9d5862ccad97767b3ad3d8020b8d7c53dd))
- *(openbao)* Remove the retired GPG recovery-key backup ([2b64c54](https://github.com/DragonBishop/data_science_cluster/commit/2b64c548aa5f8b056d77c40585afebde622fdec0))
- *(readme)* Rewrite architecture overview for current stack ([1fc0329](https://github.com/DragonBishop/data_science_cluster/commit/1fc03298adaa2c3bd23e42db42137c27ccbaefc4))

### ♻️ Refactor

- *(ansible)* Build cluster_config from the patch files listed in kustomization.yaml ([b03f4bf](https://github.com/DragonBishop/data_science_cluster/commit/b03f4bf128f99733a91af83a58174def3643972b))
- *(ansible)* Split each role's tasks into named task files ([ebefa04](https://github.com/DragonBishop/data_science_cluster/commit/ebefa04f7f410111324b545299b25f49a67e92d1))
- *(ansible)* Move the roles into the collection data_science.cluster ([2c02fef](https://github.com/DragonBishop/data_science_cluster/commit/2c02fef4a87657037dce331ca1909204fc171260))
- *(ansible)* Rename the collection to dragonbishop.cluster ([f27d23e](https://github.com/DragonBishop/data_science_cluster/commit/f27d23e530f99345ef26136695a74ee701c17a02))
- *(ansible)* Move the playbook, its variables and the full-playbook scenario into the collection ([419a763](https://github.com/DragonBishop/data_science_cluster/commit/419a76352eb6e112997372eb6d880006a24a3ed5))
- *(cilium)* Name each policy after its workload ([4f14999](https://github.com/DragonBishop/data_science_cluster/commit/4f149993b07688587c99b07b5445427c9d5e8de6))
- Standardize PostgreSQL names and reorganize Tekton resources ([d2f9ba0](https://github.com/DragonBishop/data_science_cluster/commit/d2f9ba09ecb85439123d637af22bb736fa5c98ac))
- *(flux)* One policy file per namespace and role-based file names ([45ce97b](https://github.com/DragonBishop/data_science_cluster/commit/45ce97b1663960444ae08d1a17c33a7c12791f6d))
- *(tekton)* Split Tekton into the tekton, tekton-triggers and tekton-pipelines namespaces ([15cf071](https://github.com/DragonBishop/data_science_cluster/commit/15cf071a7f10b4cbd03e34964239a018a72a3568))
- *(ansible)* Substitute values with flux envsubst and parse OpenBao output once ([18a4471](https://github.com/DragonBishop/data_science_cluster/commit/18a447193e25f5be727041888bfb78a467c21371))
- *(tests)* Simplify cluster integration verification ([8a7a8cc](https://github.com/DragonBishop/data_science_cluster/commit/8a7a8cc822dcf1c8b68a1099902fd34a997d97c8))
- *(tekton)* Remove Results and complete OpenBao snapshot configuration ([f3263c3](https://github.com/DragonBishop/data_science_cluster/commit/f3263c3aa88bb75a9f909b46a9a9c6489fa5da44))
- *(openbao)* Remove GPG keyfiles from bootstrap ([7c61184](https://github.com/DragonBishop/data_science_cluster/commit/7c611845420b4a84918a97cb949e63956b743f3b))
- [**breaking**] Split Cilium, the Gateway, OpenBao, SPIRE and Tekton into per-role folders and Kustomizations ([902d82b](https://github.com/DragonBishop/data_science_cluster/commit/902d82b84b9cdf80d4fccd5a880efaaa99992061))

### 🧪 Testing

- *(molecule)* Check cluster-config drift on the live full-playbook install ([96fa5a0](https://github.com/DragonBishop/data_science_cluster/commit/96fa5a024abd8ce6479904425e05e51056a5da68))
- *(molecule)* Template the trust base charts and check SPIRE's CA and Flux adoption ([e382d2c](https://github.com/DragonBishop/data_science_cluster/commit/e382d2c5ff5292070c80adc4a7a41035c8639eb0))
- *(opentofu)* Check the cert auth roles and the SPIRE server role ([78e57f7](https://github.com/DragonBishop/data_science_cluster/commit/78e57f7818275d152a7bdcafb0fcf205b9fe5d15))
- *(core-test)* Add Zot integration task ([a00712c](https://github.com/DragonBishop/data_science_cluster/commit/a00712cd2ff15cb48a448c2cebe0ccb8740ff5af))

### ⚙️ Miscellaneous Tasks

- *(molecule)* Start Molecule testing of the bootstrap playbook ([47b4a4b](https://github.com/DragonBishop/data_science_cluster/commit/47b4a4b2242431e1678851c231e47551f1e9ee4a))
- *(molecule)* Run role scenarios against one shared podman container ([66e3236](https://github.com/DragonBishop/data_science_cluster/commit/66e32367074815aa887afb2c8eadce0091c823c1))
- *(molecule)* Run the bootstrap playbook as the default scenario ([61f1052](https://github.com/DragonBishop/data_science_cluster/commit/61f10527f326d7ecad7cc899ff7d10cdc47d31b2))
- *(ansible)* Take collections from the ansible package and lint from the project ([c72ceed](https://github.com/DragonBishop/data_science_cluster/commit/c72ceedee65cdb25d023ecec95a46514bbcd712c))
- *(molecule)* Add unit-k3s-config, the first role unit scenario ([3c8894a](https://github.com/DragonBishop/data_science_cluster/commit/3c8894ad3cc33fa9db5ab25849a581e5160fa07b))
- *(molecule)* Add unit-k3s-stale-cilium-dir ([4a4509b](https://github.com/DragonBishop/data_science_cluster/commit/4a4509bf5b3587533ca5737bcb971ca101f41c7f))
- *(molecule)* Add unit-openbao-keyfile ([30018b5](https://github.com/DragonBishop/data_science_cluster/commit/30018b59662226fe9037b1c1171c21525dfc5391))
- *(molecule)* Add unit-openbao-no-passphrase ([c63540c](https://github.com/DragonBishop/data_science_cluster/commit/c63540cdebde2523d70035ddf0fc6a1f06df6f93))
- *(molecule)* Add unit-k3s-stale-cilium-interface ([efe08ea](https://github.com/DragonBishop/data_science_cluster/commit/efe08ea2122aacb629411804ca4ea3939b9cbe4a))
- *(molecule)* Add unit-opentofu ([4da5306](https://github.com/DragonBishop/data_science_cluster/commit/4da53060d39318f62ae4ec3dc7ea40a30ab2e380))
- *(e2e)* Bootstrap a cluster from the integration scenario on pull requests ([ce9977b](https://github.com/DragonBishop/data_science_cluster/commit/ce9977bff2110a5cb04b9807f3f7e6721d9aab05))
- *(release)* Keep the ansible collection version in step with the cluster ([91cb374](https://github.com/DragonBishop/data_science_cluster/commit/91cb374fb5e5764884cf1a769202031f2d9f7547))
- Remove gateway_api_version from cluster_config ([f6ca396](https://github.com/DragonBishop/data_science_cluster/commit/f6ca3964e003a87d8b78a21ac4a0d03350cdbd69))
- *(release)* Generate the collection's CHANGELOG.md with git-cliff ([c06b143](https://github.com/DragonBishop/data_science_cluster/commit/c06b143015e51d17e60357f00f4c40401db6b350))
- *(e2e)* Bootstrap on bare Ubuntu and Fedora VMs ([c2e5ace](https://github.com/DragonBishop/data_science_cluster/commit/c2e5ace1ed8db52e9170df1374af2b3e8c53934e))
- Install the Flux CLI version gotk-components pins ([e7da60c](https://github.com/DragonBishop/data_science_cluster/commit/e7da60ca221626096233193241ec1d0ddb75496f))
- Drop persisted checkout credentials and scope the release token ([6682206](https://github.com/DragonBishop/data_science_cluster/commit/668220633a8542e964a0b7171bf43580b31732eb))
- Run Tekton checks after cluster bootstrap ([f1c5b8c](https://github.com/DragonBishop/data_science_cluster/commit/f1c5b8cd5154bdd240c0bdeb88fc6aa5c4519c62))

## [1.2.0](https://github.com/DragonBishop/data_science_cluster/compare/v1.1.0...v1.2.0) - 2026-10-01

### ♻️ Refactor

- Centralize secret prompts in vars_prompt, allow seaweedfs.github.io egress ([7ef5bd2](https://github.com/DragonBishop/data_science_cluster/commit/7ef5bd2536d9400a7ccf28faa31a1b3389720953))
- Move environment-specific values into cluster-config ([fdf9304](https://github.com/DragonBishop/data_science_cluster/commit/fdf930413b19522742f0b7d9e810aceca4a9db4a))

## [1.1.0](https://github.com/DragonBishop/data_science_cluster/compare/v1.0.1...v1.1.0) - 2026-09-07

### 🚀 Features

- Implement k3s Data Science Cluster provisioning and update Flux tasks for GitHub App integration ([b5f39b9](https://github.com/DragonBishop/data_science_cluster/commit/b5f39b9b7d17eb8a2ca390f4f8a27a27e834dabd))

### 🐛 Bug Fixes

- *(ansible)* Migrate ansible_env to ansible_facts, pause on vault secrets, drop flux wait conditions ([0b4db0e](https://github.com/DragonBishop/data_science_cluster/commit/0b4db0eb1b7b0dccf5cde13eeed700b883a62b9d))
- *(ansible)* Update KUBECONFIG default path to use ansible_facts for consistency ([cef26d5](https://github.com/DragonBishop/data_science_cluster/commit/cef26d575898787ffb4fe1425d317e18a2863bfa))
- *(bootstrap)* Make one-command cluster bootstrap reliable ([370cde9](https://github.com/DragonBishop/data_science_cluster/commit/370cde91a15dc62eeb9064fda1f2d54d91aecacc))

## [1.0.0](https://github.com/DragonBishop/data_science_cluster/compare/v0.6.0...v1.0.0) - 2026-08-31

### 🚀 Features

- Add jsonpatch and kubernetes dependencies and their preflight checks ([58876ab](https://github.com/DragonBishop/data_science_cluster/commit/58876ab5cfe281d5ced8a44439e9c1173f583afc))
- *(ansible)* Add k3s installation tasks to the k3s role ([7173d93](https://github.com/DragonBishop/data_science_cluster/commit/7173d93f1be74cd6d29f8072714d2fb59a7334af))
- Implement firewall setup script for Kubernetes and Cilium ([5173724](https://github.com/DragonBishop/data_science_cluster/commit/5173724ac3c02b20c379b5e61c45bb1a04abc2d3))
- Update firewall configuration and apply Cilium network policies ([7cecc7a](https://github.com/DragonBishop/data_science_cluster/commit/7cecc7a8337f839b32ef981d5cac047c3ff9b08c))

## [0.6.0](https://github.com/DragonBishop/data_science_cluster/compare/v0.5.0...v0.6.0) - 2026-08-30

### 🚀 Features

- Add initial Ansible configuration and playbook for k3s cluster provisioning, update and regroup python dependencies ([e60bacd](https://github.com/DragonBishop/data_science_cluster/commit/e60bacd65a59addc952a5adeb7f9968288122238))
- Update Ansible tasks for Vault installation and configuration, including TLS setup and repository adjustments ([9916f92](https://github.com/DragonBishop/data_science_cluster/commit/9916f92371f288ff1214554d8527e397554c2ca8))
- Add Ansible tasks for k3s installation and configuration ([05e7809](https://github.com/DragonBishop/data_science_cluster/commit/05e7809ff0aeccb8213a43adc4a34770bf66d39f))
- Add configuration files for cluster settings and resource sizing, including k3s installation tasks ([ba39421](https://github.com/DragonBishop/data_science_cluster/commit/ba39421f48c6ad04509fb289d1fc5cb49347c84a))
- Update installation instructions and scripts to include envsubst for Cilium configuration ([ec8a1bf](https://github.com/DragonBishop/data_science_cluster/commit/ec8a1bf1cfdfa44e95499f407dd9c05ff74ecd59))
- Update Flux role to bootstrap GitHub repository and reconcile vault kustomization ([7788158](https://github.com/DragonBishop/data_science_cluster/commit/778815863ac55790738ae5f083c9beb768045b06))
- Add Ansible configuration and roles for Vault and k3s integration, including secret management and troubleshooting updates ([f814d81](https://github.com/DragonBishop/data_science_cluster/commit/f814d81f966ae664d40dc7c75f07f77604870e27))
- Update Cilium Helm values substitution method and enhance preflight checks; remove deprecated bootstrap script ([4e4805b](https://github.com/DragonBishop/data_science_cluster/commit/4e4805ba2fb2adff97dcda899d9d5e2206539a39))

### ♻️ Refactor

- *(vault)* Consolidate Vault deployment and initialization into the bootstrap ([07288c7](https://github.com/DragonBishop/data_science_cluster/commit/07288c7d98f119ec1ee1320844c5d361fcaea14f))
- Clean up comments and improve variable descriptions in Terraform configurations ([a0e571c](https://github.com/DragonBishop/data_science_cluster/commit/a0e571c3a8719d34be15a706149fa22947988ada))

### ⚙️ Miscellaneous Tasks

- Remove notebooks and jupyter tooling to match include_notebooks=false ([abb0dec](https://github.com/DragonBishop/data_science_cluster/commit/abb0decbf9bc52fb9a9872529725b9969f9410b6))

<!-- generated by git-cliff -->
