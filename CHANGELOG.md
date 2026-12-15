## [v5.1.0]

### Added

| Issue | Comment |
| - | - |

### Changed

| Issue | Comment |
| - | - |
| [#2883](https://github.com/wazuh/wazuh-docker/pull/2883) | Harden the Docker deployment: `certificates-conf.sh --priv` makes the `config/*/certs` directories `0700 root:root`, the password tool blocks read the new password with `read`, the agent reads its enrollment token from `wazuh-agent/agent.env` as the `wazuh-credentials` secret and stays `unhealthy` until it enrolls, and the manager cluster nodes are named `wazuh-manager`, `wazuh-master` and `wazuh-worker`; `wazuh.cluster.node` changes on upgrade unless `WAZUH_NODE_NAME` keeps the old name |
| [#2698](https://github.com/wazuh/wazuh-docker/pull/2698) | Bind multi-node indexer nodes to their DNS hostname |
| [#2461](https://github.com/wazuh/wazuh-docker/issues/2461) | Added explicit `permissions` blocks to the 4.x workflows to restrict the `GITHUB_TOKEN` scope |

### Removed

| Issue | Comment |
| - | - |

### Fixed

| Issue | Comment |
| - | - |
| [#2877](https://github.com/wazuh/wazuh-docker/issues/2877) | Stop the Wazuh manager container when `0-wazuh-init` fails, for example on an invalid `WAZUH_INDEXER_HOSTS`, instead of resolving credentials and starting the manager on a partly configured `wazuh-manager.conf` or on the one left by a previous start |
| [#2884](https://github.com/wazuh/wazuh-docker/pull/2884) | Harden the Docker deployment: `certificates-conf.sh --priv` makes the `config/*/certs` directories `0700 root:root`, the password tool blocks read the new password with `read`, the agent reads `WAZUH_ENROLLMENT_TOKEN` from an optional `wazuh-credentials` secret and stays `unhealthy` until it enrolls, and `WAZUH_NODE_NAME` defaults to the hostname with its dots as dashes |

## Prior versions

- [v5.0.1](https://github.com/wazuh/wazuh-docker/blob/v5.0.1/CHANGELOG.md)
- [v5.0.0](https://github.com/wazuh/wazuh-docker/blob/v5.0.0/CHANGELOG.md)
