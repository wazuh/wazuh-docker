## [v5.0.4]

### Added

| Issue | Comment |
| - | - |

### Changed

| Issue | Comment |
| - | - |
| [#2585](https://github.com/wazuh/wazuh-docker/pull/2585) | Adapt Allocator invocation to the new installable Python package |

### Removed

| Issue | Comment |
| - | - |

### Fixed

| Issue | Comment |
| - | - |
| [#1339](https://github.com/wazuh/wazuh-installation-assistant/issues/1339) | `tools/repository_bumper.sh` bumps a version that follows an underscore, such as the one of `wazuh-agent_X.Y.Z_amd64.deb`, and leaves a longer number alone, such as `5.0.10` in a `5.0.4` bump |
| [#2877](https://github.com/wazuh/wazuh-docker/issues/2877) | Stop the Wazuh manager container when `0-wazuh-init` fails, for example on an invalid `WAZUH_INDEXER_HOSTS`, instead of resolving credentials and starting the manager on a partly configured `wazuh-manager.conf` or on the one left by a previous start |
| [#2884](https://github.com/wazuh/wazuh-docker/pull/2884) | Harden the Docker deployment: `certificates-conf.sh --priv` makes the `config/*/certs` directories `0700 root:root`, the password tool blocks read the new password with `read`, the agent reads `WAZUH_ENROLLMENT_TOKEN` from an optional `wazuh-credentials` secret and stays `unhealthy` until it enrolls, and `WAZUH_NODE_NAME` defaults to the hostname with its dots as dashes |
| [#1344](https://github.com/wazuh/wazuh-installation-assistant/issues/1344) | `tools/repository_bumper.sh` updates `CHANGELOG.md` in the archived format: it renames the first section to the new version, keeps the entries not published yet, adds the old version to `Prior versions`, and fails when it cannot do it |

## Prior versions

- [v5.0.1](https://github.com/wazuh/wazuh-docker/blob/v5.0.1/CHANGELOG.md)
- [v5.0.0](https://github.com/wazuh/wazuh-docker/blob/v5.0.0/CHANGELOG.md)
