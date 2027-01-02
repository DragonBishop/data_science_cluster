## [5.0.0](https://github.com/DragonBishop/data_science_cluster/compare/v4.0.0...v5.0.0) - 2027-01-02

### 🚀 Features

- *(prefect)* Provision and rotate the shared administrator password ([67ab5dc](https://github.com/DragonBishop/data_science_cluster/commit/67ab5dcf9b69af4545c8cd14f6e61d8590159b28))

### 🐛 Bug Fixes

- *(pki)* [**breaking**] Refresh both CA bundles during trust rotation ([063fffe](https://github.com/DragonBishop/data_science_cluster/commit/063fffe1a0ce5818af8e5536c58d8a7e2e15c0ac))
- *(pki)* [**breaking**] Root SPIRE apart from the distributed PKI ([ea96a86](https://github.com/DragonBishop/data_science_cluster/commit/ea96a86ff964dacb02385ea457afaa58a413b51a))
- *(ansible)* Bound the wait for the Flux Kustomizations ([ad67f20](https://github.com/DragonBishop/data_science_cluster/commit/ad67f204f1ba3cee03cbc1873faf54a21ba460f8))

### ♻️ Refactor

- Rename files to kebab-case ([5ebe85a](https://github.com/DragonBishop/data_science_cluster/commit/5ebe85aea84d41f851b317e2d3a056b7b273c2ac))

### 🧪 Testing

- *(openbao)* Check grants, stored credentials and login revocation ([6ea5354](https://github.com/DragonBishop/data_science_cluster/commit/6ea535420d9c5bb1a2910a11a63796d78bb504ac))

## [4.0.0](https://github.com/DragonBishop/data_science_cluster/compare/v3.7.0...v4.0.0) - 2026-12-19

### 🚀 Features

- *(openbao)* Issue logins for the flows and ML modules ([db78a54](https://github.com/DragonBishop/data_science_cluster/commit/db78a54c586c1a80821a6de878a2dd2b49d12256))
- *(flows)* Deploy the Prefect server with Flux ([63a5129](https://github.com/DragonBishop/data_science_cluster/commit/63a5129dbca585f91c9fdfac05af7e71f32b38db))
- *(ansible)* Resolve MLflow's hostname to the Gateway ([fa6228c](https://github.com/DragonBishop/data_science_cluster/commit/fa6228cb4fafa67d6f1bd384372b1a60bbf1e069))

### 🐛 Bug Fixes

- *(k3s)* Allow rootless Buildah's mounts in containerd's AppArmor profile ([b03aeac](https://github.com/DragonBishop/data_science_cluster/commit/b03aeac138ca74d36c949d167c2fa5e0f13ee7ea))
- *(openbao)* Retire only the replaced KMIP credential ([0486a95](https://github.com/DragonBishop/data_science_cluster/commit/0486a95444b4333dcae6267d9d2171944d24ad73))

### 📚 Documentation

- Name the mise tasks ([9c0f833](https://github.com/DragonBishop/data_science_cluster/commit/9c0f833b92a23de254ea7971dac68964df3a8632))
- Describe the role and script layout ([b9bac3a](https://github.com/DragonBishop/data_science_cluster/commit/b9bac3a1c2b6d6c1e42cf942ecdc4556de8e6b75))

### ♻️ Refactor

- *(ansible)* Keep Helm values in group_vars ([160481c](https://github.com/DragonBishop/data_science_cluster/commit/160481c35f920ac87415085f895c30927a44b7e1))
- *(ansible)* Flatten the roles ([d9f8d28](https://github.com/DragonBishop/data_science_cluster/commit/d9f8d2800f6cc5d4aec030db683ac401f7676207))
- *(mise)* Pass cluster-config values to the tasks ([f3bdc40](https://github.com/DragonBishop/data_science_cluster/commit/f3bdc408da1e3f2b8d8f7c8742995ac37e749666))

### ⚙️ Miscellaneous Tasks

- Run unit, integration and e2e tests in tests.yml ([c4f0f15](https://github.com/DragonBishop/data_science_cluster/commit/c4f0f15ed68ea6470132e413c6050e532f526b3b))
- [**breaking**] Replace just with mise tasks ([b3343ef](https://github.com/DragonBishop/data_science_cluster/commit/b3343ef591d5fe2a36c1f7a0b3cb9affe9fe5932))

## [3.7.0](https://github.com/DragonBishop/data_science_cluster/compare/v3.5.0...v3.7.0) - 2026-12-17

### 🚀 Features

- *(openbao)* Unseal through OVHcloud KMS over KMIP ([dd5a23a](https://github.com/DragonBishop/data_science_cluster/commit/dd5a23a2346cd9378ddb9487c1afa268d0728999))

### 🐛 Bug Fixes

- *(uninstall)* Clean up S3 users when SeaweedFS is kept ([79333b4](https://github.com/DragonBishop/data_science_cluster/commit/79333b4e62dfcae634654e9359c61d553220e054))
- *(ansible)* Install collections into the shared folder ([5f4df46](https://github.com/DragonBishop/data_science_cluster/commit/5f4df46d66ab0508b209592d025cbde3134eab55))

### 📚 Documentation

- Describe the test layout, e2e workflows, dump option and image-build checks ([b0a71e9](https://github.com/DragonBishop/data_science_cluster/commit/b0a71e9d2dcd1ccc0e7e6622ce080ff2b52e62d4))
- Describe the new scripts, tests and config locations ([9655a01](https://github.com/DragonBishop/data_science_cluster/commit/9655a01822172e14bd373d00838563cc3b0e8ca0))

### ♻️ Refactor

- *(cluster-config)* Read the SPIFFE trust domain from SPIFFE_TRUST_DOMAIN ([6284ccc](https://github.com/DragonBishop/data_science_cluster/commit/6284cccea4ba25bdff568cbeaa2ff960c3f9db32))

### 🧪 Testing

- *(molecule)* Check that every group_vars variable routes to cluster-config ([87e26be](https://github.com/DragonBishop/data_science_cluster/commit/87e26bec67ff8b90fca692e09f9966ce9d5895de))
- *(molecule)* Render the Cilium and SPIRE charts with their role values ([ab6b8ec](https://github.com/DragonBishop/data_science_cluster/commit/ab6b8ec2ed1dca005ef3e7d3b82a6ce848ef990a))
- *(molecule)* Upgrade k3s from an older version ([213f600](https://github.com/DragonBishop/data_science_cluster/commit/213f600de36e2cdc56e71459eaed31bb96cf3a04))
- *(molecule)* Leave declined workstation trust out of the host stores ([486c056](https://github.com/DragonBishop/data_science_cluster/commit/486c05691694addfa94a31d99dbef237b592db3d))
- *(molecule)* Replace a stale desktop CA on the workstation ([3220c2c](https://github.com/DragonBishop/data_science_cluster/commit/3220c2cd9749c2a25be6b05bf0e06c5b9666511d))
- *(molecule)* Check a PKI rotation while both roots are live ([c028668](https://github.com/DragonBishop/data_science_cluster/commit/c028668337aeae74a8d24f616f54da4717d7312b))
- *(opentofu)* Run tofu test from tests/opentofu ([5302fb0](https://github.com/DragonBishop/data_science_cluster/commit/5302fb0a5ed69f48f89872810c8687162df6cdbc))

### ⚙️ Miscellaneous Tasks

- *(changelog)* List package updates under Dependencies ([29e3062](https://github.com/DragonBishop/data_science_cluster/commit/29e3062fc4103b82fc047afa3c3fdda87a6e2922))
- Keep the release and Renovate configs in .github ([baa4765](https://github.com/DragonBishop/data_science_cluster/commit/baa47652b17e7685c79239f08030eda842c91f13))

## [3.5.0](https://github.com/DragonBishop/data_science_cluster/compare/v3.4.0...v3.5.0) - 2026-12-07

### 🐛 Bug Fixes

- *(k3s)* Preserve workstation kubeconfig metadata ([bad60d8](https://github.com/DragonBishop/data_science_cluster/commit/bad60d805f01c1d3d3a12ba399647094b5159fcd))

### 📚 Documentation

- *(api)* Center cluster guides on API reference ([d036d8b](https://github.com/DragonBishop/data_science_cluster/commit/d036d8bff6e4a719d6be16d07e596b474a0117b1))

## [3.4.0](https://github.com/DragonBishop/data_science_cluster/compare/v3.3.0...v3.4.0) - 2026-12-07

### 🚀 Features

- *(k3s)* Keep names clients store in the workstation kubeconfig ([ddb59a1](https://github.com/DragonBishop/data_science_cluster/commit/ddb59a18663699d1fa4fe582835015991c7b5707))

### 🐛 Bug Fixes

- *(openbao)* Warn that lost seal keys and tokens lock out OpenBao ([63e56d2](https://github.com/DragonBishop/data_science_cluster/commit/63e56d2731ea9c7ee5d3b145e0f9298cc3343915))
- *(k3s)* Give PostgreSQL time to stop at a host shutdown ([5ae0af3](https://github.com/DragonBishop/data_science_cluster/commit/5ae0af3d5decfcb23c480fdeae72fe8aa63c7c21))

### 📚 Documentation

- Describe the CNPG resources, per-OS e2e and workstation kubeconfig ([f869904](https://github.com/DragonBishop/data_science_cluster/commit/f86990422060d3855498941c0111d0aa45ac99f0))

### 🧪 Testing

- *(molecule)* Streamline PKI rotation checks ([d1e8506](https://github.com/DragonBishop/data_science_cluster/commit/d1e8506dfc90e34731be0cfc4cdb29fbda03b9ec))

### ⚙️ Miscellaneous Tasks

- Trim comments across repository ([f4c3e00](https://github.com/DragonBishop/data_science_cluster/commit/f4c3e0052b097e624aed6594b2823d1898e0cf8c))

## [3.3.0](https://github.com/DragonBishop/data_science_cluster/compare/v3.2.0...v3.3.0) - 2026-12-07

### 🐛 Bug Fixes

- *(devcontainer)* Clear the image-build scan findings ([2730fc4](https://github.com/DragonBishop/data_science_cluster/commit/2730fc4d959ed6cb2b5b817a5c16c5c815b08b6e))

### 📚 Documentation

- Describe ansible-core, Python 3.15, the collection requirements and the image-build SVID name ([31bd834](https://github.com/DragonBishop/data_science_cluster/commit/31bd834f0ef6161e12612cdd77304b8e6d236886))

## [3.2.0](https://github.com/DragonBishop/data_science_cluster/compare/v3.1.0...v3.2.0) - 2026-12-07

### ♻️ Refactor

- *(ansible)* Run the bootstrap and rotation playbooks as role lists ([3039d01](https://github.com/DragonBishop/data_science_cluster/commit/3039d01e998e189900a5569353db1eb967b7ac08))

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
- *(workstation-trust)* Trust the CAs on CachyOS ([cd5dbde](https://github.com/DragonBishop/data_science_cluster/commit/cd5dbde7d395590452e5213b5de392d596a6eb4e))
- *(opentofu)* Own SeaweedFS's S3 admin key pair in OpenTofu ([7fa8d7c](https://github.com/DragonBishop/data_science_cluster/commit/7fa8d7c02a2b306f2c78ef62c359cbb15f6c0f7a))
- *(opentofu)* Prompt for the Grafana and SeaweedFS admin passwords ([48537a0](https://github.com/DragonBishop/data_science_cluster/commit/48537a04fdf8accf46130385e501094c0d7caaee))
- *(k3s)* Remove images unused for KUBELET_IMAGE_MAXIMUM_GC_AGE ([802b802](https://github.com/DragonBishop/data_science_cluster/commit/802b8026388aa5ae35bffe05594dc4de59450898))
- *(devcontainer)* Start the in-cluster devcontainer on demand with a persistent workspace ([fc8d973](https://github.com/DragonBishop/data_science_cluster/commit/fc8d973bb3a130ae698e42d0c25f8a049df67368))
- *(ansible)* Move the cluster onto new PKI generations with just trust-rotate ([d355c05](https://github.com/DragonBishop/data_science_cluster/commit/d355c058a94ff7066ed5900a5ebdf1e5f092b39c))

### 🐛 Bug Fixes

- *(ansible)* Read OpenBao's status through kubectl exec and guard the admin login steps ([e004325](https://github.com/DragonBishop/data_science_cluster/commit/e004325e2035bd6adf7d1539bbb0047ed03c32b7))
- *(ansible)* Preserve trust generation order ([d856155](https://github.com/DragonBishop/data_science_cluster/commit/d856155756c58ba5acd9f7f64ef2014267a808d7))

### 📚 Documentation

- Describe SeaweedFS all-in-one and devcontainer publishing ([aabe90c](https://github.com/DragonBishop/data_science_cluster/commit/aabe90c76476c8b8598ecd650c574a93aa4dbdd7))
- Describe PKI rotation through generations ([7e8030f](https://github.com/DragonBishop/data_science_cluster/commit/7e8030f7b07343a249a339b2547016eca7d4aef6))

### ♻️ Refactor

- *(openbao)* Deploy server/ and security/ from one openbao Kustomization ([060d16c](https://github.com/DragonBishop/data_science_cluster/commit/060d16ceabb02ddcc8fb7701ec5c2b50c669add7))
- *(tekton)* Run workloads in tekton-ci and the controllers and Dashboard in tekton-pipelines ([eb47381](https://github.com/DragonBishop/data_science_cluster/commit/eb4738166cedb9a4d9edab3c294fbb87f1e33e16))
- *(openbao)* [**breaking**] Remove the Raft snapshot chain ([4a271d3](https://github.com/DragonBishop/data_science_cluster/commit/4a271d3c1302a1802915baa38f37d62164d833e1))

### 🧪 Testing

- *(e2e)* Pass the typed admin passwords and run ZAP only on dispatch ([458ca8e](https://github.com/DragonBishop/data_science_cluster/commit/458ca8e419c2e2caa1cf53b1c7d70e28ca27fb78))
- *(molecule)* Rotate the PKI in the full-playbook scenario ([e66e4d8](https://github.com/DragonBishop/data_science_cluster/commit/e66e4d847ac640f19e16085773cfbc94c15f0c89))

### ⚙️ Miscellaneous Tasks

- *(release)* Relabel prior releases as 2.7.0 through 2.9.0 ([50a1676](https://github.com/DragonBishop/data_science_cluster/commit/50a16763f379c271c396fa5255ffdb9251477d84))

## [2.9.0](https://github.com/DragonBishop/data_science_cluster/compare/v2.8.0...v2.9.0) - 2026-11-30

### 🚀 Features

- *(workstation-trust)* Trust the CAs on Arch ([6e3fe1d](https://github.com/DragonBishop/data_science_cluster/commit/6e3fe1da44bf12d7960e67372eba6f0167929530))

### 🐛 Bug Fixes

- *(k3s)* Stop pods gracefully at shutdown and collect terminated pods ([98e6160](https://github.com/DragonBishop/data_science_cluster/commit/98e61600b9e8d6d2d4d59c966c24f8a2d8f49f61))
- *(ansible)* Run core-test only when Flux is provisioned ([51e0451](https://github.com/DragonBishop/data_science_cluster/commit/51e0451141b60a85f08a180679c54414f83b1c06))
- Queue Cilium endpoint creation and mark the SeaweedFS master ready sooner ([e0e7703](https://github.com/DragonBishop/data_science_cluster/commit/e0e77032c7c0b636389a7ed2a2e122e54ea9dc69))

### ♻️ Refactor

- *(ansible)* Print the Grafana login only when it exists ([1d3e24f](https://github.com/DragonBishop/data_science_cluster/commit/1d3e24fc5d463ef9d6c01462653fd13877e12fa0))

## [2.8.0](https://github.com/DragonBishop/data_science_cluster/compare/v2.7.0...v2.8.0) - 2026-11-22

### 🚀 Features

- *(ansible)* Add the workstation_trust playbook ([7091955](https://github.com/DragonBishop/data_science_cluster/commit/7091955c5d59c4855850c1ad31f87a387fd141b8))

### 🐛 Bug Fixes

- *(ansible)* Print credentials at the end of every run ([d1e54a8](https://github.com/DragonBishop/data_science_cluster/commit/d1e54a8b7db1c619e5a6896b2af9bbf14b672f65))
- *(k3s)* Raise the host's inotify limits ([a372a43](https://github.com/DragonBishop/data_science_cluster/commit/a372a43e5629ec8b153e38129d68cc4845bd5ea1))

## [2.7.0](https://github.com/DragonBishop/data_science_cluster/compare/v2.6.0...v2.7.0) - 2026-11-22

### 🚀 Features

- *(ansible)* End every playbook run with core-test ([7ab45a8](https://github.com/DragonBishop/data_science_cluster/commit/7ab45a8284cbea159d481ae5e9dc26da0f81e75a))
- *(bootstrap)* Prompt to trust the desktop and OpenBao CAs ([4cdb5a0](https://github.com/DragonBishop/data_science_cluster/commit/4cdb5a08d8052e70dc246f7b2cc85ea05441c270))
- *(metrics)* Add Prometheus, Alertmanager, and Grafana ([9705474](https://github.com/DragonBishop/data_science_cluster/commit/9705474f5a342c704bb162da76bbf81057188722))
- *(metrics)* Serve Cilium and Hubble metrics over TLS ([d2fc77d](https://github.com/DragonBishop/data_science_cluster/commit/d2fc77d5e680c8b82d32598b7f51987187c4ca9f))
- *(storage)* Provision Loki’s SeaweedFS bucket and credentials ([566e7b2](https://github.com/DragonBishop/data_science_cluster/commit/566e7b2cbbcec12a15cd8ce05f915b2ac829154c))
- *(observability)* Deploy Loki ([616a390](https://github.com/DragonBishop/data_science_cluster/commit/616a3909a86b7a0258a226a667fbcd5f174cbbd2))
- *(observability)* Collect Kubernetes logs with Alloy ([eadcf92](https://github.com/DragonBishop/data_science_cluster/commit/eadcf9214ad7e79c18fa366eac8bfcad6fbc6886))
- *(openbao)* Provision Zot S3 access and push credentials ([4728f76](https://github.com/DragonBishop/data_science_cluster/commit/4728f76b28b0689e0708b3b700f105158bc276bd))
- *(k3s)* Configure Zot as the cluster mirror registry ([f81c85e](https://github.com/DragonBishop/data_science_cluster/commit/f81c85ed4eb9fe3af51638c97fa3877ef3d354ba))

### 🐛 Bug Fixes

- *(ci)* Run Tekton integration tests after cluster bootstrap ([b3b2673](https://github.com/DragonBishop/data_science_cluster/commit/b3b267343018e5a06200ffb415594613ffca94a1))

### 📚 Documentation

- *(openbao)* Remove the retired GPG recovery-key backup ([97cafe9](https://github.com/DragonBishop/data_science_cluster/commit/97cafe9bfdc94a63570aa0969b355466df2399bf))
- *(readme)* Rewrite architecture overview for current stack ([6b5a6c7](https://github.com/DragonBishop/data_science_cluster/commit/6b5a6c78aed7f84149dcd1d75df47ac4049ef4b6))

### ♻️ Refactor

- [**breaking**] Split Cilium, the Gateway, OpenBao, SPIRE and Tekton into per-role folders and Kustomizations ([36c65bf](https://github.com/DragonBishop/data_science_cluster/commit/36c65bf2e0317874bd623ec895b259f3ab80279d))

### 🧪 Testing

- *(core-test)* Add Zot integration task ([e5b2c51](https://github.com/DragonBishop/data_science_cluster/commit/e5b2c51c50c65902eaee829b8bfdfabc70e24eed))

### ⚙️ Miscellaneous Tasks

- Drop persisted checkout credentials and scope the release token ([d62b009](https://github.com/DragonBishop/data_science_cluster/commit/d62b0097e266a2cbf77d110ccdf10319711c006f))
- Run Tekton checks after cluster bootstrap ([42eaef7](https://github.com/DragonBishop/data_science_cluster/commit/42eaef7d8966b1ab7dac226d04f3e5a3c4147341))

## [2.6.0](https://github.com/DragonBishop/data_science_cluster/compare/v2.5.0...v2.6.0) - 2026-11-14

### 🚀 Features

- *(openbao)* Use Raft storage, static auto-unseal and scheduled snapshots ([aa11e30](https://github.com/DragonBishop/data_science_cluster/commit/aa11e30049798530a1d02a00a0540266b0b74626))
- *(cluster)* Add Postgres standby and compress base backups ([10563ae](https://github.com/DragonBishop/data_science_cluster/commit/10563aeb1c975e976be8298e8e2fb28b9509a98a))

### 🐛 Bug Fixes

- *(k3s)* Allow signals between stacked AppArmor container labels ([09289fe](https://github.com/DragonBishop/data_science_cluster/commit/09289fe09790cb16db399e2d94d5dda17fc59119))
- *(k3s)* Leave Gateway API CRDs to Flux ([6d83510](https://github.com/DragonBishop/data_science_cluster/commit/6d83510d19e4e7d34d0dfc48e320c453d542e25a))
- *(openbao)* Report generated credentials when provisioning fails ([3aa345e](https://github.com/DragonBishop/data_science_cluster/commit/3aa345e798db6e6bca32b0ea0787141d8dc14f4e))

### 📚 Documentation

- *(openbao)* Document external credential custody and recovery ([91e7b93](https://github.com/DragonBishop/data_science_cluster/commit/91e7b93de4cd8e889311a94854d9e224db4df603))
- Correct stale descriptions and rewrite prose for readability ([a02490b](https://github.com/DragonBishop/data_science_cluster/commit/a02490b51ae1f38019d187621a91b5802dadd9a4))

### ♻️ Refactor

- *(tekton)* Remove Results and complete OpenBao snapshot configuration ([068f6cd](https://github.com/DragonBishop/data_science_cluster/commit/068f6cd992019bc8d6d0137018f8f674b1e15aa9))
- *(openbao)* Remove GPG keyfiles from bootstrap ([b9a6340](https://github.com/DragonBishop/data_science_cluster/commit/b9a63406f35f737233db3eaf131bbb0e6c587b36))

### ⚙️ Miscellaneous Tasks

- *(e2e)* Bootstrap on bare Ubuntu and Fedora VMs ([053c90e](https://github.com/DragonBishop/data_science_cluster/commit/053c90e88a01ef5895c3d46d6681519317ab9d0b))
- Install the Flux CLI version gotk-components pins ([b0292b0](https://github.com/DragonBishop/data_science_cluster/commit/b0292b0249506589e4b7f0c80bf329c0f83019ad))

## [2.5.0](https://github.com/DragonBishop/data_science_cluster/compare/v2.4.1...v2.5.0) - 2026-11-04

### 🚀 Features

- *(ansible)* Upgrade k3s to the pinned version and refuse downgrades ([427024f](https://github.com/DragonBishop/data_science_cluster/commit/427024f3f672892ab8450d9866ad19de4229d74d))
- *(postgres)* Bootstrap postgres-cluster from the backup archive ([094148b](https://github.com/DragonBishop/data_science_cluster/commit/094148b6160d9c4a179be1926718182b8f0285be))

## [2.4.1](https://github.com/DragonBishop/data_science_cluster/compare/v2.4.0...v2.4.1) - 2026-11-01

### 🐛 Bug Fixes

- *(cert-manager)* Restrict issuer token requests (#78) ([9a9ccc6](https://github.com/DragonBishop/data_science_cluster/commit/9a9ccc6d976263aad6d508910845863dbdc62ca0))
- *(gateway)* Use cluster.internal for shared TLS ([f8d10e5](https://github.com/DragonBishop/data_science_cluster/commit/f8d10e5de924c298ddb70dc091ad29a3d3ba4d92))
- *(gateway)* Require namespace approval for routes ([c96a8d6](https://github.com/DragonBishop/data_science_cluster/commit/c96a8d6e0fd1e1341e363e1c338f54351bf861dc))
- *(pki)* Constrain the shared certificate signing profile ([9782247](https://github.com/DragonBishop/data_science_cluster/commit/97822476b59a9721c5740f74da1b8bc61e4e7951))
- *(security)* Remove cached OpenBao login and consolidate access policy ([2a93e8e](https://github.com/DragonBishop/data_science_cluster/commit/2a93e8ea42da5ba826a1952576c41cceebde6926))
- *(csi)* Use kubelet tokens for OpenBao mounts ([c2ee98e](https://github.com/DragonBishop/data_science_cluster/commit/c2ee98e453bb67bb230e531631f2d150faa424e1))

### ♻️ Refactor

- *(tests)* Simplify cluster integration verification ([9f05a53](https://github.com/DragonBishop/data_science_cluster/commit/9f05a538c2eff84c589052f58bad079cb9efbb42))

## [2.4.0](https://github.com/DragonBishop/data_science_cluster/compare/v2.3.0...v2.4.0) - 2026-10-30

### 🚀 Features

- *(openbao)* Remove the rotate-credentials CronJob ([5816342](https://github.com/DragonBishop/data_science_cluster/commit/581634228f88d7d51c00700e5660e815c1731a16))
- *(openbao)* Run the CSI provider and download the secrets-aws plugin ([58a200b](https://github.com/DragonBishop/data_science_cluster/commit/58a200bef86b1fc2b9cea9a9604bc74e24d6010a))
- *(openbao)* Manage Barman's SeaweedFS key pairs and the CSI logins ([734cc58](https://github.com/DragonBishop/data_science_cluster/commit/734cc580fff6e79b744be6da2a47e75bd029d53f))

### 🐛 Bug Fixes

- *(ansible)* Apply the baseline network policy before the workloads installed ahead of Flux ([7b40d95](https://github.com/DragonBishop/data_science_cluster/commit/7b40d95294c01edefece43c1261ad01f6a0e2868))
- *(e2e)* Stabilize OpenBao PKI and Postgres verification ([b818ded](https://github.com/DragonBishop/data_science_cluster/commit/b818ded5289e1ee8a5fce88bfc4dfbcb5e791da0))

### 📚 Documentation

- Describe login delivery through the Secrets Store CSI driver ([d892cc4](https://github.com/DragonBishop/data_science_cluster/commit/d892cc45ab09d2a4bc22a5cc791b2f5df90ecfab))

## [2.3.0](https://github.com/DragonBishop/data_science_cluster/compare/v2.2.0...v2.3.0) - 2026-10-29

### 🚀 Features

- *(seaweedfs)* Serve HTTPS between master, filer, volume and S3 ([427fbd8](https://github.com/DragonBishop/data_science_cluster/commit/427fbd89ff2deffd241cfa60c85545a7d321022e))

### 🧪 Testing

- *(opentofu)* Check the cert auth roles and the SPIRE server role ([40a6d40](https://github.com/DragonBishop/data_science_cluster/commit/40a6d408a95931636583aefbacda951881abaa57))

## [2.2.0](https://github.com/DragonBishop/data_science_cluster/compare/v2.1.0...v2.2.0) - 2026-10-28

### 🚀 Features

- *(ansible)* Install cert-manager, trust-manager and OpenBao before Flux ([0d41d49](https://github.com/DragonBishop/data_science_cluster/commit/0d41d49e24a22a2bc23e724dd27632e844bd831e))
- *(spire)* Install SPIRE before Flux with its CA signed by OpenBao's root ([3735e41](https://github.com/DragonBishop/data_science_cluster/commit/3735e41682d0c557d0177ce8a5d5027817b111ca))
- *(flux)* Require SPIFFE mTLS between the Flux controllers ([d7e7506](https://github.com/DragonBishop/data_science_cluster/commit/d7e7506f26de9c97fedc8904293c9ec98c01c29b))
- *(openbao)* Replace ESO with SVID logins and a daily rotate-credentials CronJob ([4db0178](https://github.com/DragonBishop/data_science_cluster/commit/4db017884e640f823ea911a51bbf22a1c3ef2558))

### ♻️ Refactor

- Standardize PostgreSQL names and reorganize Tekton resources ([24647f1](https://github.com/DragonBishop/data_science_cluster/commit/24647f1d7497122c2776ca86c44c00a582b88f4a))
- *(flux)* One policy file per namespace and role-based file names ([e5da2a4](https://github.com/DragonBishop/data_science_cluster/commit/e5da2a4979c9dab047a82f1fcc4af74ba669c9cf))
- *(tekton)* Split Tekton into the tekton, tekton-triggers and tekton-pipelines namespaces ([29c7524](https://github.com/DragonBishop/data_science_cluster/commit/29c75246c0e0101ffd5ae00681136593f8cd70d3))
- *(ansible)* Substitute values with flux envsubst and parse OpenBao output once ([51b6a71](https://github.com/DragonBishop/data_science_cluster/commit/51b6a71f4bacdab2f65e461b1e156d13c3818b34))

### 🧪 Testing

- *(molecule)* Check cluster-config drift on the live full-playbook install ([972901a](https://github.com/DragonBishop/data_science_cluster/commit/972901aa8d7dcee6c3d5299d4a8432b31bf52c2b))
- *(molecule)* Template the trust base charts and check SPIRE's CA and Flux adoption ([1a8c9a2](https://github.com/DragonBishop/data_science_cluster/commit/1a8c9a2128c9c047d3e5287141bd8ae77477aadb))

## [2.1.0](https://github.com/DragonBishop/data_science_cluster/compare/v2.0.0...v2.1.0) - 2026-10-23

### 🚀 Features

- *(cilium)* Receivers name every caller, from their own namespace too ([6d26f75](https://github.com/DragonBishop/data_science_cluster/commit/6d26f750b35ab578e9e1719a2fecd043dee358af))

### 🐛 Bug Fixes

- *(ansible-lint)* Lint the collection offline from the repository root ([2cd2842](https://github.com/DragonBishop/data_science_cluster/commit/2cd2842560c1233a80c8adb83ef39f37bbbb0cf2))
- *(cilium)* Keep the API port in cluster-default a string ([45d6cbd](https://github.com/DragonBishop/data_science_cluster/commit/45d6cbd63ec0fa33105dcafc3de07deb9ebf9856))

### 📚 Documentation

- *(ansible)* Ready the collection for Galaxy ([67a25ff](https://github.com/DragonBishop/data_science_cluster/commit/67a25ffe56225bc3eeb9bebb0518f7f907ce6f62))

### ♻️ Refactor

- *(ansible)* Rename the collection to dragonbishop.cluster ([12a94e8](https://github.com/DragonBishop/data_science_cluster/commit/12a94e851b7212717b3847c43bd9e89aa58ad4a5))
- *(ansible)* Move the playbook, its variables and the full-playbook scenario into the collection ([1305376](https://github.com/DragonBishop/data_science_cluster/commit/1305376dfd4777c8473abae312fe0aaf17d97821))
- *(cilium)* Name each policy after its workload ([6ebd09a](https://github.com/DragonBishop/data_science_cluster/commit/6ebd09a4cb9f4644a261719ffd4002656b175e0c))

### ⚙️ Miscellaneous Tasks

- Remove gateway_api_version from cluster_config ([b75c0d1](https://github.com/DragonBishop/data_science_cluster/commit/b75c0d1d377459f7dd013d77ea0eeea6871a54c9))
- *(release)* Generate the collection's CHANGELOG.md with git-cliff ([dd1f025](https://github.com/DragonBishop/data_science_cluster/commit/dd1f025ec7f20ce7a9f9b9570392f0468946da6e))

## [2.0.0](https://github.com/DragonBishop/data_science_cluster/compare/v1.2.0...v2.0.0) - 2026-10-12

### 🚀 Features

- Add CILIUM_HELM_RETRIES configuration for Helm installation retries ([d374f63](https://github.com/DragonBishop/data_science_cluster/commit/d374f63d3f425e859cdf2db53d5ed409c10f5047))
- [**breaking**] Replace Vault with OpenBao ([db20bd2](https://github.com/DragonBishop/data_science_cluster/commit/db20bd2a5a771891dc4af618d01101031e06595d))
- [**breaking**] Replace Vault Secrets Operator with External Secrets Operator ([54e0465](https://github.com/DragonBishop/data_science_cluster/commit/54e0465cee3059ab4bc1ef3d597cc8c95de80a94))
- *(network)* [**breaking**] Apply a default-deny baseline with named additional policies ([77e0c11](https://github.com/DragonBishop/data_science_cluster/commit/77e0c11ca08164805ba0ec758bc352c8ce4014e0))
- *(ansible)* Ask for the OpenBao root token up front, only when OpenBao is already initialized ([9eeec41](https://github.com/DragonBishop/data_science_cluster/commit/9eeec4180f51502599a0fe6113db554db8225d67))
- *(ansible)* Verify what terraform/openbao configured after each apply ([fa1f70d](https://github.com/DragonBishop/data_science_cluster/commit/fa1f70dae53c8267f49c8291727d20435af6cb2b))

### 🐛 Bug Fixes

- *(uninstall)* Leave bpffs mounted and require a reboot before reinstalling ([57f8b1b](https://github.com/DragonBishop/data_science_cluster/commit/57f8b1b8c58f713820361a6e689cc6caf58e4674))
- *(cilium)* Audit network policy and add LocalDirectPolicy for bao ([4eb556a](https://github.com/DragonBishop/data_science_cluster/commit/4eb556adc3204220e96759bc03ce5f6bc535fc5d))
- *(ansible)* Prompt for the OpenBao root token when none is available ([e86bf05](https://github.com/DragonBishop/data_science_cluster/commit/e86bf0523be9c01c21871727c984879c8511ceb5))
- *(ansible)* Stop reporting changes on every bootstrap re-run ([0d348c7](https://github.com/DragonBishop/data_science_cluster/commit/0d348c76d7e4f871fca407ad2736b7c11147b810))
- *(k3s)* Give the bootstrap user write access to the kubeconfig ([52cf7c0](https://github.com/DragonBishop/data_science_cluster/commit/52cf7c0d724de48f3f70dd12482510649c876bf8))
- Update e2e workflow and sync tasks to use FLUX_GIT_BRANCH for dynamic branch handling ([11a659e](https://github.com/DragonBishop/data_science_cluster/commit/11a659ed928bb7932b8e8f2c398a10ae138111e2))

### ♻️ Refactor

- *(ansible)* Build cluster_config from the patch files listed in kustomization.yaml ([b7ac561](https://github.com/DragonBishop/data_science_cluster/commit/b7ac5615883968671d4c772e6b658af1c5b30c8f))
- *(ansible)* Split each role's tasks into named task files ([220bc38](https://github.com/DragonBishop/data_science_cluster/commit/220bc38016eb592f9aa42bc77bd486c5ba0eb933))
- *(ansible)* Move the roles into the collection data_science.cluster ([87b1a50](https://github.com/DragonBishop/data_science_cluster/commit/87b1a509ef88c055b81c4a3e427f0b6fe4962265))

### ⚙️ Miscellaneous Tasks

- *(molecule)* Start Molecule testing of the bootstrap playbook ([1ebaef8](https://github.com/DragonBishop/data_science_cluster/commit/1ebaef8338d19d1eb7607b4168d79c7c382816a7))
- *(molecule)* Run role scenarios against one shared podman container ([35106e1](https://github.com/DragonBishop/data_science_cluster/commit/35106e15451c31078ec2d1bbabc6db438c22a1d8))
- *(molecule)* Run the bootstrap playbook as the default scenario ([574eb38](https://github.com/DragonBishop/data_science_cluster/commit/574eb385403960a8b582da781cd19308e5cd334e))
- *(ansible)* Take collections from the ansible package and lint from the project ([5f11162](https://github.com/DragonBishop/data_science_cluster/commit/5f111621a4285bf46e9208d82364054366a25855))
- *(molecule)* Add unit-k3s-config, the first role unit scenario ([e731f90](https://github.com/DragonBishop/data_science_cluster/commit/e731f901b39246223b55ed7d886954265507129f))
- *(molecule)* Add unit-k3s-stale-cilium-dir ([9137592](https://github.com/DragonBishop/data_science_cluster/commit/9137592ea6d8e5dbaa7a8507433d8a15073ebdab))
- *(molecule)* Add unit-openbao-keyfile ([04727f7](https://github.com/DragonBishop/data_science_cluster/commit/04727f77f524d9cd5e8caefa3b8482bc0543d17f))
- *(molecule)* Add unit-openbao-no-passphrase ([9c2e536](https://github.com/DragonBishop/data_science_cluster/commit/9c2e53606fb03d75ed3df73381ec70a3ceca0df8))
- *(molecule)* Add unit-k3s-stale-cilium-interface ([e251958](https://github.com/DragonBishop/data_science_cluster/commit/e2519581210008bc96219437b8d69973eb99e8c5))
- *(molecule)* Add unit-opentofu ([47518c9](https://github.com/DragonBishop/data_science_cluster/commit/47518c90aff52d57a139dbf8c8cc78edf4c9312e))
- *(e2e)* Bootstrap a cluster from the integration scenario on pull requests ([afb70e7](https://github.com/DragonBishop/data_science_cluster/commit/afb70e799f08ab412be453e4df2a0360a058c7b4))
- *(release)* Keep the ansible collection version in step with the cluster ([d188922](https://github.com/DragonBishop/data_science_cluster/commit/d188922df08c1ade1a89d5bf2a4b8d4223758807))

## [1.2.0](https://github.com/DragonBishop/data_science_cluster/compare/v1.1.0...v1.2.0) - 2026-10-01

### ♻️ Refactor

- Centralize secret prompts in vars_prompt, allow seaweedfs.github.io egress ([731677e](https://github.com/DragonBishop/data_science_cluster/commit/731677ebf77b33ad400c1ac4ab4bb3e15c1b6c33))
- Move environment-specific values into cluster-config ([224eaf7](https://github.com/DragonBishop/data_science_cluster/commit/224eaf78f8b6378ca568543f8ed50c24d0c4cab7))

## [1.1.0](https://github.com/DragonBishop/data_science_cluster/compare/v1.0.1...v1.1.0) - 2026-09-07

### 🚀 Features

- Implement k3s Data Science Cluster provisioning and update Flux tasks for GitHub App integration ([81f23c6](https://github.com/DragonBishop/data_science_cluster/commit/81f23c6c32746f15d7b5fc8fce681ae0dbbadc5d))

### 🐛 Bug Fixes

- *(ansible)* Migrate ansible_env to ansible_facts, pause on vault secrets, drop flux wait conditions ([8f52990](https://github.com/DragonBishop/data_science_cluster/commit/8f52990fb5a7ab16d25c4ff9483090eaaf598f21))
- *(ansible)* Update KUBECONFIG default path to use ansible_facts for consistency ([a751cbb](https://github.com/DragonBishop/data_science_cluster/commit/a751cbb5f5039f4c0cb1a1f1c18b207cbc2bc1ec))
- *(bootstrap)* Make one-command cluster bootstrap reliable ([21b9384](https://github.com/DragonBishop/data_science_cluster/commit/21b93845bbcc610bff4d5f139bdf3ea71c0e0877))

## [1.0.0](https://github.com/DragonBishop/data_science_cluster/compare/v0.6.0...v1.0.0) - 2026-08-31

### 🚀 Features

- Add jsonpatch and kubernetes dependencies and their preflight checks ([5fc34ee](https://github.com/DragonBishop/data_science_cluster/commit/5fc34ee4e16aac436532b80db3c8ad815377e664))
- *(ansible)* Add k3s installation tasks to the k3s role ([9ec9f23](https://github.com/DragonBishop/data_science_cluster/commit/9ec9f23c5b08c9e6ee6abc6f64d9ea1b988498b2))
- Implement firewall setup script for Kubernetes and Cilium ([395ef6f](https://github.com/DragonBishop/data_science_cluster/commit/395ef6f95bc7d33d55ae7ee3b6be04e677f377f2))
- Update firewall configuration and apply Cilium network policies ([f61248f](https://github.com/DragonBishop/data_science_cluster/commit/f61248fc5483bb33b809acb8b1023ace395dad76))

## [0.6.0](https://github.com/DragonBishop/data_science_cluster/compare/v0.5.0...v0.6.0) - 2026-08-30

### 🚀 Features

- Add initial Ansible configuration and playbook for k3s cluster provisioning, update and regroup python dependencies ([1a67084](https://github.com/DragonBishop/data_science_cluster/commit/1a67084523d1a0aa5e52d7281ff850ec55be3222))
- Update Ansible tasks for Vault installation and configuration, including TLS setup and repository adjustments ([ca21885](https://github.com/DragonBishop/data_science_cluster/commit/ca218858e10ba64f88be7c72dd762cbbea8ae446))
- Add Ansible tasks for k3s installation and configuration ([384d3b9](https://github.com/DragonBishop/data_science_cluster/commit/384d3b97a804fb4e11382cc99feb816763c97ab0))
- Add configuration files for cluster settings and resource sizing, including k3s installation tasks ([4cb0758](https://github.com/DragonBishop/data_science_cluster/commit/4cb075814bd06d85afabb6b1ca315eab7c68b326))
- Update installation instructions and scripts to include envsubst for Cilium configuration ([713d9a5](https://github.com/DragonBishop/data_science_cluster/commit/713d9a583a9ca9604ac9fa028bfe927e4dc52ca0))
- Update Flux role to bootstrap GitHub repository and reconcile vault kustomization ([6fc392b](https://github.com/DragonBishop/data_science_cluster/commit/6fc392b0a241ab3113f5d69cf4f131b2e33cedf9))
- Add Ansible configuration and roles for Vault and k3s integration, including secret management and troubleshooting updates ([c3f5b1f](https://github.com/DragonBishop/data_science_cluster/commit/c3f5b1fc563d378a3fe3365859c98298812bc1ca))
- Update Cilium Helm values substitution method and enhance preflight checks; remove deprecated bootstrap script ([a63bac0](https://github.com/DragonBishop/data_science_cluster/commit/a63bac04dfcd33d5c59efb2f946e990d49634867))

### ♻️ Refactor

- *(vault)* Consolidate Vault deployment and initialization into the bootstrap ([11e5f86](https://github.com/DragonBishop/data_science_cluster/commit/11e5f861c5a01edb7d12a2996c135fec73b06e07))
- Clean up comments and improve variable descriptions in Terraform configurations ([a0545f5](https://github.com/DragonBishop/data_science_cluster/commit/a0545f5d13f281f6edc25bd4e6682b4d154c88be))

### ⚙️ Miscellaneous Tasks

- Remove notebooks and jupyter tooling to match include_notebooks=false ([c191cb1](https://github.com/DragonBishop/data_science_cluster/commit/c191cb1ba721be52cd14b3d9d9265ccc483ac62c))

<!-- generated by git-cliff -->
