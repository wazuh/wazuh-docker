## [v5.0.1]

### Added

| Issue | Comment |
| - | - |

### Changed

| Issue | Comment |
| - | - |
| [#PR](https://github.com/wazuh/wazuh-docker/pull/PR) | Read the agent's `WAZUH_ENROLLMENT_TOKEN` from an optional `wazuh-credentials` secret, so `docker inspect` does not show it; the environment still takes precedence |
| [#2585](https://github.com/wazuh/wazuh-docker/pull/2585) | Adapt Allocator invocation to the new installable Python package |

### Removed

| Issue | Comment |
| - | - |

### Fixed

| Issue | Comment |
| - | - |
| [#PR](https://github.com/wazuh/wazuh-docker/pull/PR) | Make the `config/*/certs` directories `0700 root:root` with `certificates-conf.sh --priv`, so the host group with gid 101 cannot read the private keys |
| [#PR](https://github.com/wazuh/wazuh-docker/pull/PR) | Make the password tool blocks read the new password with `read`, so it is not in the shell history or the process list, and keep a missing final newline from joining two `.env` keys |
| [#PR](https://github.com/wazuh/wazuh-docker/pull/PR) | Report the agent container `unhealthy` while `client.keys` is empty, and stage the enrollment token again on every start until the agent enrolls, so a new token works without removing the volume |
| [#PR](https://github.com/wazuh/wazuh-docker/pull/PR) | Default `WAZUH_NODE_NAME` and the `to_be_replaced_by_hostname` node name to the hostname with its dots as dashes, since the master refuses a worker name with a dot |

## Prior versions

- [v5.0.0](https://github.com/wazuh/wazuh-docker/blob/v5.0.0/CHANGELOG.md)
