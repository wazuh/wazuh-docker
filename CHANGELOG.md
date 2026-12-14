## [v5.1.0]

### Added

| Issue | Comment |
| - | - |

### Changed

| Issue | Comment |
| - | - |
| [#PR](https://github.com/wazuh/wazuh-docker/pull/PR) | Read the agent enrollment token from `wazuh-agent/agent.env`, mounted as the `wazuh-credentials` secret, instead of the Compose environment, so `docker inspect` does not show it; a 5.0 deployment creates the file on upgrade |
| [#PR](https://github.com/wazuh/wazuh-docker/pull/PR) | Name the manager cluster nodes `wazuh-manager`, `wazuh-master` and `wazuh-worker` after their hosts; `wazuh.cluster.node` changes on upgrade unless `WAZUH_NODE_NAME` is set to the old name |
| [#6124](https://github.com/wazuh/internal-devel-requests/issues/6124) | Bind multi-node indexer nodes to their DNS hostname |
| [#2461](https://github.com/wazuh/wazuh-docker/issues/2461) | Added explicit `permissions` blocks to the 4.x workflows to restrict the `GITHUB_TOKEN` scope |

### Removed

| Issue | Comment |
| - | - |

### Fixed

| Issue | Comment |
| - | - |

## Prior versions

- [v5.0.1](https://github.com/wazuh/wazuh-docker/blob/v5.0.1/CHANGELOG.md)
- [v5.0.0](https://github.com/wazuh/wazuh-docker/blob/v5.0.0/CHANGELOG.md)
