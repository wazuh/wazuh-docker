## [v5.0.0]

### Added

| Issue | Comment |
| - | - |
| [#2835](https://github.com/wazuh/wazuh-docker/issues/2835) | Document how to provide the indexer `setup.yml` (index template settings and ISM policies) to the single-node and multi-node indexers |
| [#2724](https://github.com/wazuh/wazuh-docker/pull/2724) | Check the signature of the Wazuh packages and the checksum of `tini` before installing them in the images |
| [#2706](https://github.com/wazuh/wazuh-docker/issues/2706) | Add Wazuh indexer dependencies on builder final stage |
| [#2717](https://github.com/wazuh/wazuh-docker/pull/2717) | Start the Docker integration tests from PR labels |
| [#2619](https://github.com/wazuh/wazuh-docker/issues/2619) | Add CA verification |
| [#2606](https://github.com/wazuh/wazuh-docker/issues/2606) | Support the unified `WAZUH_MANAGER_ENDPOINT` connection URL in the Wazuh agent, alongside `WAZUH_MANAGER_SERVER` and `WAZUH_MANAGER_PORT` |
| [#2524](https://github.com/wazuh/wazuh-docker/issues/2524) | Set authd password in agents installation. |
| [#2460](https://github.com/wazuh/wazuh-docker/issues/2460) | Added bump-issue-link support for Revert Stage Bump. |
| [#2491](https://github.com/wazuh/wazuh-docker/pull/2491) | Add integration test module docs |
| [#2188](https://github.com/wazuh/wazuh-docker/issues/2188) | Implement the wazuh-docker integration testing module |
| [#2320](https://github.com/wazuh/wazuh-docker/issues/2320) | Support Revert bump functionality in wazuh-docker |
| [#2276](https://github.com/wazuh/wazuh-docker/issues/2276) | Add `--set-as-main` flag support to repository bumper — `wazuh-docker` |

### Changed

| Issue | Comment |
| - | - |
| [#2874](https://github.com/wazuh/wazuh-docker/pull/2874) | Name the manager cluster nodes `wazuh-master`, `wazuh-worker` and `wazuh-manager` after their hosts, and default `WAZUH_NODE_NAME` to the hostname with its dots as dashes, since the master refuses a worker name with a dot |
| [#2857](https://github.com/wazuh/wazuh-docker/issues/2857) | Find the indexer security plugin tools and configuration under `wazuh-indexer-security/`, the name of the Wazuh security plugin fork, falling back to `opensearch-security/`, in the indexer image scripts and `check-default-credentials.sh`, and write the indexer DN lists before the credentials resolver creates the keystore, so the multi-node indexers that do not mount `admin.pem` start without a restart |
| [#2850](https://github.com/wazuh/wazuh-docker/issues/2850) | Raise the default heap of every Wazuh indexer node in the single-node and multi-node stacks from 1 GB to 2 GB, set from `INDEXER_HEAP_SIZE`, and align the documented RAM minimums (8 GB single-node, 16 GB multi-node) |
| [#2834](https://github.com/wazuh/wazuh-docker/issues/2834) | Move the migration from 4.x out of `upgrade.md` to its own page, `migration.md`, so the upgrade page covers only upgrades between 5.x releases |
| [#2828](https://github.com/wazuh/wazuh-docker/issues/2828) | Stop mounting and copying the manager's indexer client certificate (`<node>.pem`), which the manager no longer configures, following wazuh/wazuh#41513 |
| [#2829](https://github.com/wazuh/wazuh-docker/pull/2829) | Describe the 5.0.0 product in the docs and the image comments without the pre-release chronology: remove the upgrade from 5.0.0 RC 1 and the `wazuh-wui` pre-release note, and compare with 4.x where it applies |
| [#2817](https://github.com/wazuh/wazuh-docker/issues/2817) | Complete the migration from 4.x in `upgrade.md`: keep the agents out on multi-node by resetting the `nginx` ports, map the 4.x mounted files and volumes to 5.0, and snapshot and restore the 4.x alerts |
| [#2764](https://github.com/wazuh/wazuh-docker/issues/2764) | Align the docs with the 5.0.0 code and packages: published `export/credentials.env`, environment variables, missing certificate pair messages, certificates tool URLs, Docker backup, and the `remoted` bind address comment |
| [#2758](https://github.com/wazuh/wazuh-docker/issues/2758) | Make the Wazuh dashboard listen on `443` inside the container in the single-node and multi-node stacks, as the image, the package and the Kubernetes deployment do |
| [#2743](https://github.com/wazuh/wazuh-docker/issues/2743) | Adapt the images and stacks to the RC 2 per-package credentials and `/etc/wazuh-manager`, and build the final images on `amazonlinux:2023-minimal` with pre-pulled base images |
| [#2728](https://github.com/wazuh/wazuh-docker/issues/2728) | Mount the Server API certificate issued by `wazuh-certs-tool.sh` on the manager node that runs the API |
| [#2716](https://github.com/wazuh/wazuh-docker/issues/2716) | Rename the `wazuh-wui` Server API user to `wazuh-internal-client`, following wazuh/wazuh#40066. The `WAZUH_MANAGER_WUI_PASSWORD` key keeps its name |
| [#2674](https://github.com/wazuh/wazuh-docker/issues/2674) | Adapt Docker images to install-time credential generation |
| [#2676](https://github.com/wazuh/wazuh-docker/issues/2676) | Replace manual `authd.pass`/`<endpoint>` writing in the agent's `0-wazuh-init` with `WAZUH_ENROLLMENT_TOKEN` support, following wazuh/wazuh#39063 |
| [#2652](https://github.com/wazuh/wazuh-docker/issues/2652) | Mount the Wazuh manager agent listener certificate, and forward `--agent-san` to the certificate creation tool |
| [#2635](https://github.com/wazuh/wazuh-docker/issues/2635) | Honour the scheme given in `WAZUH_INDEXER_HOSTS`, and drop the `<ssl>` block from the indexer configuration when it resolves to `http` |
| [#2621](https://github.com/wazuh/wazuh-docker/pull/2621) | Change cluster key assigment |
| [#2622](https://github.com/wazuh/wazuh-docker/issues/2622) | Check the Wazuh API accounts of every manager node in `check-default-credentials.sh`, and document the worker step of the multi-node password change |
| [#2643](https://github.com/wazuh/wazuh-docker/pull/2643) | Remove the OpenSearch demo users from the indexer image, add `password-tool.sh` to change the indexer and API passwords of a running deployment, and stop publishing the indexer port `9200` |
| [#2601](https://github.com/wazuh/wazuh-docker/issues/2601) | Regenerate the manager self-signed server certificate per container at first boot |
| [#2564](https://github.com/wazuh/wazuh-docker/issues/2564) | Add default AI assistant encryption key in the post installation script |
| [#2581](https://github.com/wazuh/wazuh-docker/pull/2581) | Change Codebuild runners to Github runners |
| [#2537](https://github.com/wazuh/wazuh-docker/issues/2537) | Update deployment for Wazuh Indexer 5.0.0 RBAC |
| [#2539](https://github.com/wazuh/wazuh-docker/pull/2539) | Add new WF for changelog check |
| [#2502](https://github.com/wazuh/wazuh-docker/pull/2502) | Change artifact upload and download |
| [#2471](https://github.com/wazuh/wazuh-docker/pull/2471) | Change runners on repository workflows 5.x |
| [#2446](https://github.com/wazuh/wazuh-docker/pull/2446) | PR revamp modifications 5.x |
| [#2399](https://github.com/wazuh/wazuh-docker/pull/2399) | Forbid pr_check workflow execution in draft PRs |
| [#2375](https://github.com/wazuh/wazuh-docker/issues/2375) | Unification of user UID and GID |
| [#2392](https://github.com/wazuh/wazuh-docker/issues/2392) | Wazuh indexer engine requirements |
| [#2356](https://github.com/wazuh/wazuh-docker/issues/2356) | Image build process update |
| [#2333](https://github.com/wazuh/wazuh-docker/issues/2333) | Add new path on artifact_urls file |
| [#2341](https://github.com/wazuh/wazuh-docker/issues/2341) | Unable to generate single component in `Procedure_push_docker_images` |
| [#2276](https://github.com/wazuh/wazuh-docker/issues/2276) | Adapt bumper workflows to change main branch |
| [#2288](https://github.com/wazuh/wazuh-docker/issues/2288) | Ensure default values are used for variables and passwords |
| [#2283](https://github.com/wazuh/wazuh-docker/issues/2283) | Docker - Ensure correct Wazuh manager certificates ownership |
| [#2278](https://github.com/wazuh/wazuh-docker/issues/2278) | Docker - Standarize Artifact URL keys |
| [#2266](https://github.com/wazuh/wazuh-docker/pull/2266) | Modify artifact URLs file name. |
| [#2218](https://github.com/wazuh/wazuh-docker/issues/2218) | URL presigned file -  Update the Wazuh Docker image creation workflow |
| [#2264](https://github.com/wazuh/wazuh-docker/pull/2264) | Updated wazuh-docker documentation config and tooling versions to meet new standards. |
| [#2250](https://github.com/wazuh/wazuh-docker/issues/2250) | Align cert generation steps with current cert-tool ip validation |
| [#2229](https://github.com/wazuh/wazuh-docker/issues/2229) | Modify Healthchecks |
| [#2229](https://github.com/wazuh/wazuh-docker/issues/2229) | Add deployment healthchecks |
| [#2242](https://github.com/wazuh/wazuh-docker/pull/2242) | Update artifact generation jobs to use wz-linux dedicated runner group |
| [#2237](https://github.com/wazuh/wazuh-docker/issues/2237) | Error during Wazuh manager entrypoint |
| [#2230](https://github.com/wazuh/wazuh-docker/issues/2230) | Adapt PR test for workflow_dispatch option |
| [#2227](https://github.com/wazuh/wazuh-docker/issues/2227) | Wazuh Manager/agent Separation - Breaking changes summary |
| [#2222](https://github.com/wazuh/wazuh-docker/issues/2222) | Errors in wazuh-docker PR Test |
| [#2206](https://github.com/wazuh/wazuh-docker/issues/2206) | Development - Separate Agent/Manager - Docker - Adapt image build process |
| [#2217](https://github.com/wazuh/wazuh-docker/pull/2217) | Remove revision input |
| [#2196](https://github.com/wazuh/wazuh-docker/issues/2196) | Build images script improvement |
| [#2197](https://github.com/wazuh/wazuh-docker/issues/2197) | Missing documentation in the wazuh-docker repository |
| [#2195](https://github.com/wazuh/wazuh-docker/pull/2195) | Add Wazuh version and revision into wazuh-certs-tool and config file |
| [#2172](https://github.com/wazuh/wazuh-docker/issues/2172) | Improve S3 artifact URLs handling |
| [#2164](https://github.com/wazuh/wazuh-docker/issues/2164) | Allow building separate targets |
| [#2179](https://github.com/wazuh/wazuh-docker/pull/2179) | Add developement option when tag name is only version without stage |
| [#2178](https://github.com/wazuh/wazuh-docker/pull/2178) | Add IMAGE_TAG stage reference |
| [#2171](https://github.com/wazuh/wazuh-docker/issues/2171) | Remove Wazuh agent configuration template |
| [#2156](https://github.com/wazuh/wazuh-docker/issues/2156) | Docker - Ensure `run_as` set to true for every deployment alternative |
| [#2150](https://github.com/wazuh/wazuh-docker/pull/2150) | Change macOS and Windows deployment documentation |
| [#2131](https://github.com/wazuh/wazuh-docker/pull/2131) | Modify docker build image process |
| [#2136](https://github.com/wazuh/wazuh-docker/pull/2136) | Update documentation for Wazuh Docker image builder and workflow usage |
| [#2081](https://github.com/wazuh/wazuh-docker/pull/2081) | Configure deployment with environment variables |
| [#2058](https://github.com/wazuh/wazuh-docker/pull/2058) | Modify Wazuh components install method |
| [#2054](https://github.com/wazuh/wazuh-docker/pull/2054) | Image builder Workflow Rebuild |
| [#2108](https://github.com/wazuh/wazuh-docker/issues/2108) | Remove the Filebeat references and update the Wazuh dashboard plugin references to `opensearch_dashboards.yml` |
| [#2072](https://github.com/wazuh/wazuh-docker/pull/2072) | Exclude the customized configuration files from the image build |
| [#1933](https://github.com/wazuh/wazuh-docker/issues/1933) | Remove Wazuh Manager deprecated daemons and CLI tools |
| [#1891](https://github.com/wazuh/wazuh-docker/issues/1891) | DevOps - Docker - OpenSearch 3.0 deprecated settings |

### Removed

| Issue | Comment |
| - | - |
| [#2788](https://github.com/wazuh/wazuh-docker/issues/2788) | Remove the `notify` job of the image build workflow, which opened an "Artifactory vulnerabilities update" issue in `wazuh-automation` for every release or stage tag: the Docker images vulnerability scan is now automated in `wazuh-automation` |
| [#2762](https://github.com/wazuh/wazuh-docker/issues/2762) | Remove the undocumented `/wazuh-migration` path from the manager image: it copied 4.x files (including `global.db`, which 5.0 refuses) into the manager on start; the supported path is the 4.x to 5.0 manager migration of wazuh/wazuh, now documented for Docker in the upgrade guide |

### Fixed

| Issue | Comment |
| - | - |
| [#PR](https://github.com/wazuh/wazuh-docker/pull/PR) | Make the `config/*/certs` directories `0700 root:root` in `certificates-conf.sh --priv`, so the host group with gid 101 cannot read the node private keys |
| [#PR](https://github.com/wazuh/wazuh-docker/pull/PR) | Pass the Wazuh agent enrollment token as the `wazuh-credentials` Compose secret (`wazuh-agent/agent.env`), so it is not kept in the container settings |
| [#PR](https://github.com/wazuh/wazuh-docker/pull/PR) | Print password tool commands that read the new password instead of carrying it, so it does not end up in the shell history |
| [#PR](https://github.com/wazuh/wazuh-docker/pull/PR) | Stage the Wazuh agent enrollment token again on every start until the agent is enrolled, and report the agent container unhealthy while `client.keys` is empty |
| [#2855](https://github.com/wazuh/wazuh-docker/issues/2855) | Retry the tini download up to 5 times and show the HTTP error when it fails, in the Wazuh manager and Wazuh agent images, so a transient GitHub error no longer stops the image build |
| [#2796](https://github.com/wazuh/wazuh-docker/issues/2796) | Exit the Wazuh agent container with a non-zero code when the agent fails to start or one of its daemons stops running, for example when the manager refuses the enrollment token, instead of staying `Up` with no agent; add a healthcheck to the agent Compose file |
| [#2792](https://github.com/wazuh/wazuh-docker/issues/2792) | Point the Wazuh indexer container to the problems reported above it when `resolve-credentials.sh --prestart` fails, passwords or certificates, instead of always to `config/credentials/indexer.env` and `credentials-conf.sh` |
| [#2797](https://github.com/wazuh/wazuh-docker/issues/2797) | Copy the certificates of each node by exact file name in `certificates-conf.sh`, so a node whose name is a prefix of another, as `node-1` and `node-10`, no longer receives the certificate and the private key of the other |
| [#2790](https://github.com/wazuh/wazuh-docker/issues/2790) | Stop the Wazuh dashboard container with an `UNSAFE` line when its group cannot read `opensearch_dashboards.yml` or a TLS file it uses, instead of a Node `ENOENT` stack trace on `/etc/wazuh-dashboard` |
| [#2771](https://github.com/wazuh/wazuh-docker/issues/2771) | Restore `diffutils` in the final Wazuh agent image, dropped when it moved to `amazonlinux:2023-minimal`, so FIM `report_changes` can generate content diffs again |
| [#2793](https://github.com/wazuh/wazuh-docker/issues/2793) | Write at every start only the Wazuh dashboard settings whose environment variable is set, so a mounted `opensearch_dashboards.yml` keeps the rest, and update only the `default` entry of `wazuh_core.hosts`. The image now ships the file with the container defaults |
| [#2791](https://github.com/wazuh/wazuh-docker/issues/2791) | Ignore the `wazuh-ca/` directory of the single-node and multi-node stacks, which holds the root CA private key `root-ca.key` |
| [#2795](https://github.com/wazuh/wazuh-docker/issues/2795) | Ship the Wazuh agent image with empty logs instead of the `ossec.log` written by the package installer in the builder stage, and stop passing the `WAZUH_MANAGER_ENDPOINT` placeholder to the package installation |
| [#2780](https://github.com/wazuh/wazuh-docker/issues/2780) | Drop the `/var/log/dnf.log` and `/var/log/dnf.rpm.log` `<localfile>` blocks the agent package adds in the builder stage, which the final agent image does not have, and fail the build if `ossec.conf` monitors a file missing from the image |
| [#2776](https://github.com/wazuh/wazuh-docker/pull/2776) | Fixing integration tests |
| [#1154](https://github.com/wazuh/wazuh-installation-assistant/issues/1154) | Fix partial password changes when password-tool.sh failed in the middle of the password change process |
| [#2742](https://github.com/wazuh/wazuh-docker/issues/2742) | Build the final images from the production packages with `build-images.sh --release`, instead of falling back to the pre-release packages of the `VERSION.json` stage while the GitHub release is still a draft or the GitHub API is rate-limited |
| [#2756](https://github.com/wazuh/wazuh-docker/issues/2756) | Stop the manager before `password-tool.sh` writes the rotated `wazuh-manager` password into its keystore, and keep the manager supervisor from killing the container during a restart or reload |
| [#2760](https://github.com/wazuh/wazuh-docker/issues/2760) | Stop publishing and exposing `514/udp`, which the Wazuh manager 5.0 does not listen on, and let `opensearch_dashboards.yml` be mounted as a single file by writing its settings through the file instead of `sed -i` |
| [#2723](https://github.com/wazuh/wazuh-docker/issues/2723) | Remove the stale `internal_options.conf` entry from the Wazuh manager `PERMANENT_DATA_EXCP` list, so `wazuh-manager-internal-options.conf` overrides survive upgrades, and fail the image build when a listed path does not exist |
| [#2721](https://github.com/wazuh/wazuh-docker/issues/2721) | Stop `certificates-conf.sh` when `wazuh-certs-tool.sh` fails or `wazuh-certificates/` is missing, and give `config.yml` back to the user who ran it with `sudo` |
| [#2720](https://github.com/wazuh/wazuh-docker/issues/2720) | Download the `artifact_urls` file of the requested version in `build-images.sh` instead of reusing a leftover `artifact_urls.yaml`, and add `-a/--artifact-urls` to build from a given file |
| [#2719](https://github.com/wazuh/wazuh-docker/issues/2719) | Report that the Wazuh agent connects without verifying the manager when no TLS material is configured |
| [#2690](https://github.com/wazuh/wazuh-docker/pull/2690) | Unset INDEXER_PASSWORD and DASHBOARD_PASSWORD after keystore write |
| [#2675](https://github.com/wazuh/wazuh-docker/issues/2675) | Fixed `docker-agent` package generation: seed the `CHANGE_MANAGER_ENDPOINT` placeholder in the Dockerfile itself instead of relying on the installer, which stopped writing it without an enrollment token |
| [#2664](https://github.com/wazuh/wazuh-docker/pull/2664) | Enable strict TLS hostname verification by default between the dashboard and the indexer |
| [#2628](https://github.com/wazuh/wazuh-docker/issues/2628) | Persist the Wazuh manager `data` directory on a named volume in the single-node and multi-node deployments, so the deployed detection content survives recreating the container, and refresh the content the image owns from the image on every start |
| [#2629](https://github.com/wazuh/wazuh-docker/issues/2629) | Append `opensearch_security.cookie.ttl` when missing from `opensearch_dashboards.yml` instead of silently discarding `OPENSEARCH_SECURITY_COOKIE_TTL`; removed the `PATTERN`, `CHECKS_*`, `APP_TIMEOUT`, `API_SELECTOR`, `IP_SELECTOR`, `IP_IGNORE` and `WAZUH_MONITORING_*` environment variables, which no longer correspond to any setting the dashboard plugin accepts |
| [#2638](https://github.com/wazuh/wazuh-docker/issues/2638) | Fixed manager/dashboard environment variable attribution and documented missing manager variables |
| [#2631](https://github.com/wazuh/wazuh-docker/issues/2631) | Escape special sed replacement characters so passwords and keys with &, \, or the delimiter are no longer corrupted or silently discarded |
| [#2632](https://github.com/wazuh/wazuh-docker/issues/2632) | Fix agent re creation and re-enrollment |
| [#2626](https://github.com/wazuh/wazuh-docker/issues/2626) | Supervise the manager daemons from the entrypoint and exit if a critical one dies, so `restart: always` can bring the container back instead of it staying up indefinitely with a dead API |
| [#2634](https://github.com/wazuh/wazuh-docker/issues/2634) | Default WAZUH_CLUSTER_BIND_ADDR to 0.0.0.0 so the published manager image actually starts |
| [#2630](https://github.com/wazuh/wazuh-docker/issues/2630) | Fixed WAZUH_INDEXER_HOSTS parsing: hosts without an explicit port, URLs with a scheme, and bracketed IPv6 addresses were silently mangled instead of being parsed correctly, and unparseable values were written to the config without any error |
| [#2627](https://github.com/wazuh/wazuh-docker/issues/2627) | Fixed manager and dashboard healthchecks to correctly detect failures instead of always reporting healthy |
| [#2604](https://github.com/wazuh/wazuh-docker/issues/2604) | Adapt Wazuh manager image to new enroll process |
| [#2594](https://github.com/wazuh/wazuh-docker/issues/2594) | Added `diffutils` to the Wazuh agent image so FIM `report_changes` can generate content diffs |
| [#2590](https://github.com/wazuh/wazuh-docker/issues/2590) | Restore `WAZUH_MANAGER_PORT` support in the Wazuh agent image and document the enrollment variables removed in 5.0.0 |
| [#2578](https://github.com/wazuh/wazuh-docker/issues/2578) | Report skipped bumps in the repository bumper workflow |
| [#2584](https://github.com/wazuh/wazuh-docker/issues/2584) | Adapt certificate deployment to the unified manager certificate layout (root:wazuh-manager 0640, dir 1770) |
| [#2563](https://github.com/wazuh/wazuh-docker/pull/2563) | Fixed changelog check workflow to accept Prior versions entries |
| [#2529](https://github.com/wazuh/wazuh-docker/issues/2529) | Fix bumper workflow failure when bump produces no changes |
| [#2477](https://github.com/wazuh/wazuh-docker/issues/2477) | Bumper script issue when the tag is set to false |
| [#2443](https://github.com/wazuh/wazuh-docker/issues/2443) | Fix reported WF vulnerabilities |
| [#2422](https://github.com/wazuh/wazuh-docker/issues/2422) | Adapt Wazuh manager healthcheck with local binaries |
| [#2337](https://github.com/wazuh/wazuh-docker/issues/2337) | The Wazuh Docker image cannot be built during the Nightly |
| [#35457](https://github.com/wazuh/wazuh/issues/35457) | Docker and AMI workflows failing during stage release (v5.0.0-beta1) |
| [#2274](https://github.com/wazuh/wazuh-docker/issues/2274) | PR check issues |
| [#2271](https://github.com/wazuh/wazuh-docker/issues/2271) | Wazuh manager Healthcheck |
| [#2258](https://github.com/wazuh/wazuh-docker/issues/2258) | Delete WAZUH_AGENT_GROUPS of Wazuh 5.0.0 images build |
| [#2128](https://github.com/wazuh/wazuh-docker/issues/2128) | Development - DevOps 5.0 adaptation - Docker - Delete lists directory references |

## Prior versions
- []()
