## [v5.1.0]

### Added

| Issue | Comment |
| - | - |

### Changed

| Issue | Comment |
| - | - |
| [#2897](https://github.com/wazuh/wazuh-docker/issues/2897) | The manager init reads the certificate paths it checks with `wazuh-manager-conf` instead of parsing the XML configuration, and reports an invalid configuration instead of silently checking the default paths |
| [#2883](https://github.com/wazuh/wazuh-docker/pull/2883) | Harden the Docker deployment: `certificates-conf.sh --priv` makes the `config/*/certs` directories `0700 root:root`, the password tool blocks read the new password with `read`, the agent reads its enrollment token from `wazuh-agent/agent.env` as the `wazuh-credentials` secret and stays `unhealthy` until it enrolls, and the manager cluster nodes are named `wazuh-manager`, `wazuh-master` and `wazuh-worker`; `wazuh.cluster.node` changes on upgrade unless `WAZUH_NODE_NAME` keeps the old name |
| [#2698](https://github.com/wazuh/wazuh-docker/pull/2698) | Bind multi-node indexer nodes to their DNS hostname |
| [#2461](https://github.com/wazuh/wazuh-docker/issues/2461) | Added explicit `permissions` blocks to the 4.x workflows to restrict the `GITHUB_TOKEN` scope |

### Removed

| Issue | Comment |
| - | - |

### Fixed

| Issue | Comment |
| - | - |

## Prior versions

- [v5.0.4](https://github.com/wazuh/wazuh-docker/blob/v5.0.4/CHANGELOG.md)
- [v5.0.1](https://github.com/wazuh/wazuh-docker/blob/v5.0.1/CHANGELOG.md)
- [v5.0.0](https://github.com/wazuh/wazuh-docker/blob/v5.0.0/CHANGELOG.md)
