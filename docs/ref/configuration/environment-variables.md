# Environment Variables in Wazuh Docker Deployment

This document outlines the environment variables applicable to the Wazuh Docker deployment, covering the Wazuh Manager, Indexer, Dashboard, and Agent components. It also explains how to override configuration settings using environment variables.

## Table of Contents

- [Environment Variables in Wazuh Docker Deployment](#environment-variables-in-wazuh-docker-deployment)
  - [Table of Contents](#table-of-contents)
  - [Wazuh Manager](#wazuh-manager)
  - [Wazuh Indexer](#wazuh-indexer)
  - [Wazuh Dashboard](#wazuh-dashboard)
  - [Wazuh Agent](#wazuh-agent)
  - [Overriding Configuration Files with Environment Variables](#overriding-configuration-files-with-environment-variables)

---

## Wazuh Manager

The Wazuh Manager container accepts the following environment variables, which can be set in the `docker-compose.yml` file under the `environment` section:

```yaml
secrets:
  - source: manager_credentials
    target: wazuh-credentials
environment:
  - WAZUH_NODE_NAME=wazuh-manager
  - WAZUH_NODE_TYPE=master
  - WAZUH_CLUSTER_KEY=
  - WAZUH_CLUSTER_NODES=
  - WAZUH_CLUSTER_BIND_ADDR=0.0.0.0
  - WAZUH_INDEXER_HOSTS=wazuh.indexer:9200
```

**Variable Descriptions:**

- `WAZUH_INDEXER_MANAGER_PASSWORD`, `WAZUH_MANAGER_API_PASSWORD`, `WAZUH_MANAGER_WUI_PASSWORD`: the passwords of the indexer account `wazuh-manager` and of the Wazuh API accounts `wazuh` and `wazuh-internal-client`, read from `config/credentials/manager.env`, which `tools/utils/deployment/credentials-conf.sh` creates and the Compose file mounts as the `wazuh-credentials` secret. They can also be set in the environment, which takes precedence over the file. They are required on the first start and are stored then; later changes to them have no effect. See [Credentials](../credentials.md).
- `WAZUH_CREDENTIALS_FILE`: where the credentials secret is mounted. Default: `/run/secrets/wazuh-credentials`. Set it only to mount the file somewhere else; the container then refuses to start if the file is missing.
- `INDEXER_PASSWORD`: accepted, in the environment only, as an alias of `WAZUH_INDEXER_MANAGER_PASSWORD`. `INDEXER_USERNAME` is ignored: the manager always authenticates to the indexer as `wazuh-manager`.
- `WAZUH_NODE_NAME`: This node's cluster name, written to `<cluster><node_name>`, and the value of `wazuh.cluster.node` in the events. Letters, digits, `_` and `-` only: the master refuses a worker with any other character (`Error 3060 - Invalid node name format`). Defaults to the container hostname with its dots replaced by dashes, so `wazuh.worker` runs as `wazuh-worker`, the name the Compose files set.
- `WAZUH_NODE_TYPE`: Either `master` or `worker`, written to `<cluster><node_type>`. Any other value (including unset) is treated as `master`.
- `WAZUH_CLUSTER_KEY`: The cluster authentication key shared by every master/worker node, written to `<cluster><key>`. Unset, a single manager generates its own key on its first start, and the multi-node managers share the one kept in the `wazuh-cluster-key` volume. Set it when the manager nodes cannot share that volume, for example on separate hosts. See [Manager cluster key](../security.md#manager-cluster-key).
- `WAZUH_CLUSTER_NODES`: Space-separated list written to `<cluster><nodes>`: the address of the master node. Set it on every node, master and workers (the compose files set `wazuh.master` on both).
- `WAZUH_CLUSTER_BIND_ADDR`: Address the cluster service binds to, written to `<cluster><bind_addr>`. Defaults to `0.0.0.0`.
- `WAZUH_INDEXER_HOSTS`: Comma-separated list of indexer nodes (for example `wazuh.indexer:9200`, or `host1:9200,host2:9200` for multiple nodes), written to `<indexer><hosts>`. Each entry is `[scheme://]host[:port]`: the scheme defaults to `https` and the port to `9200`. Every entry must use the same scheme; with `http`, the `<ssl>` block is removed.
- `/wazuh-config-mount`: not a variable, but the fixed path where a directory with the manager's own configuration files can be mounted. Its content is copied over the packaged files on every start, for example `/wazuh-config-mount/etc/wazuh-manager.conf` over `/etc/wazuh-manager/wazuh-manager.conf`. Its `etc/` subdirectory goes to the configuration directory `/etc/wazuh-manager`, everything else to `/var/wazuh-manager`.
- `WAZUH_REMOTE_BIND_ADDR`: Address `remoted` listens on for agent traffic, written to `<remote><https><bind_addr>` and `<remote><legacy><local_ip>`. Defaults to `0.0.0.0`, the same as the packaged configuration; set it to restrict the agent listeners to one address.

---

## Wazuh Indexer

The Wazuh Indexer services (`single-node` and `multi-node`) use the following environment variable:

```yaml
secrets:
  - source: indexer_credentials
    target: wazuh-credentials
environment:
  - OPENSEARCH_JAVA_OPTS=-Xms${INDEXER_HEAP_SIZE:-2g} -Xmx${INDEXER_HEAP_SIZE:-2g}
  - NODES_DN=CN=wazuh.indexer,OU=Wazuh,O=Wazuh,L=California,C=US
```

**Variable Descriptions:**

- `WAZUH_INDEXER_ADMIN_PASSWORD`, `WAZUH_INDEXER_KIBANASERVER_PASSWORD`, `WAZUH_INDEXER_MANAGER_PASSWORD`: the passwords of the indexer accounts `admin`, `kibanaserver` and `wazuh-manager`, read from `config/credentials/indexer.env`, mounted as the `wazuh-credentials` secret, or from the environment, which takes precedence. `WAZUH_CREDENTIALS_FILE` works as on the manager. They are required on the first start of the node, when their digests are written, and have no effect afterwards. See [Credentials](../credentials.md).
- `NODES_DN`: semicolon-separated distinguished names of the indexer nodes' certificates, written to `plugins.security.nodes_dn` together with the DN of the node's own mounted certificate. The node rejects cluster members whose certificate is not listed.
- `ADMIN_DN`: distinguished name of the admin certificate, written to `plugins.security.authcz.admin_dn`. By default it is read from the mounted `certs/admin.pem`; a node that does not mount it falls back to `CN=admin,OU=Wazuh,O=Wazuh,L=California,C=US`. `securityadmin.sh` and `password-tool.sh` need it.
- Certificate tools do not agree on the order of the attributes in a subject, and the indexer compares these DNs as strings. Both lists are therefore written with each DN in both orders, so certificates issued with either order are accepted.
- `OPENSEARCH_JAVA_OPTS`: Sets JVM heap size and other Java options. The Compose files set the heap of every indexer node from `INDEXER_HEAP_SIZE` (default `2g`), so it can be changed without editing the file: `INDEXER_HEAP_SIZE=4g docker compose up -d`. Keep the heap of all the nodes under half of the host memory, since the managers and the dashboard run on the same host.

---

## Wazuh Dashboard
The Wazuh Dashboard container accepts the following environment variables, which should be set in the `docker-compose.yml` file:
```yaml
secrets:
  - source: dashboard_credentials
    target: wazuh-credentials
environment:
  - WAZUH_API_URL=https://wazuh.manager
  - API_USERNAME=wazuh-internal-client
```
**Variable Descriptions:**
- `WAZUH_API_URL`: Base URL of the Wazuh API, used for querying and visualizing security data.
- `WAZUH_INDEXER_KIBANASERVER_PASSWORD`, `WAZUH_MANAGER_WUI_PASSWORD`: the passwords the Dashboard authenticates with, to the Wazuh Indexer as `kibanaserver` and to the Wazuh API as `wazuh-internal-client`, read from `config/credentials/dashboard.env`, mounted as the `wazuh-credentials` secret, or from the environment, which takes precedence. `WAZUH_CREDENTIALS_FILE` works as on the manager. They are stored in the dashboard keystore on the first start and have no effect afterwards. See [Credentials](../credentials.md).
- `API_USERNAME`: the Wazuh API account the Dashboard uses, `wazuh-internal-client`.
- `DASHBOARD_PASSWORD` and `API_PASSWORD`: accepted, in the environment only, as aliases of the two passwords above. `DASHBOARD_USERNAME` is ignored: the Dashboard always authenticates to the indexer as `kibanaserver`.
These variables are critical for enabling communication between the Wazuh Dashboard, the Wazuh Indexer, and the Wazuh API.
---
## Wazuh Agent

The Wazuh Agent container uses the following environment variables to dynamically update the `ossec.conf` configuration file at runtime. `WAZUH_ENROLLMENT_TOKEN` is read from `wazuh-agent/agent.env`, which the Compose file mounts as the `wazuh-credentials` secret, so `docker inspect` does not show it; a value in the environment takes precedence over the file. The other variables can go in either place:

```yaml
secrets:
  - source: agent_credentials
    target: wazuh-credentials
environment:
  - WAZUH_AGENT_NAME=my-agent
```

```text
# wazuh-agent/agent.env
WAZUH_ENROLLMENT_TOKEN=<token minted by the manager>
```

**Variable Descriptions:**

- `WAZUH_ENROLLMENT_TOKEN`: One-shot enrollment token, minted by the manager (`POST /agents/enrollment-tokens`). This is the only way to enroll — there is no password-based enrollment. The token's own address is what gets written to `<agent><manager><endpoint>`; mutually exclusive with `WAZUH_MANAGER_ENDPOINT`/`WAZUH_MANAGER_SERVER` below, which the container refuses if both are set. See [Enrolling with a token](#enrolling-with-a-token).
- `WAZUH_AGENT_NAME`: Agent name used on enrollment, written to `<agent><enrollment><agent_name>`. Defaults to `wazuh-agent-<container hostname>`.
- `WAZUH_MANAGER_ENDPOINT`: The whole manager connection as one value, `host[:port][/prefix]`, written to `<agent><manager><endpoint>`. A component left out is filled in with its default, port `1517` and prefix `/wazuh-manager/`, so `wazuh.manager` is written out as `wazuh.manager:1517/wazuh-manager/`. A `https://` scheme is accepted and dropped. Only meaningful without a token — see [Setting the connection without a token](#setting-the-connection-without-a-token).
- `WAZUH_MANAGER_CA`: Path, inside the container, to the CA that signs the manager's HTTPS certificate. Written to `<agent><ssl><certificate_authorities>`. `WAZUH_REGISTRATION_CA`, the name the package installer uses for the same setting, is accepted as an alias. Not needed with a token that embeds the manager's CA — see below.

### Enrolling with a token

`WAZUH_ENROLLMENT_TOKEN` decodes to the manager's address and, depending on how it
was minted, either the manager's CA embedded in it or a pin to verify a fetched
one against. Decoding happens twice: once here, by `wazuh-agentd --show-token`, to
get the address for `<endpoint>`; and once more by the agent itself at its first
start, which is what actually fetches the CA, verifies it, enrolls, and writes the
trust anchor (`/var/ossec/etc/certs/root-ca.pem`) and `client.keys`. Neither
`WAZUH_MANAGER_CA` nor `WAZUH_AGENT_SSL_VERIFICATION` is needed for this: the token
supplies its own trust anchor.

The token itself is staged at `/var/ossec/etc/enrollment_token`, mode `600`, owner
`root:root`. The agent deletes it once it succeeds, or once the manager has
definitively refused it (unknown, expired, revoked, or already used past `max_uses`); a
transient failure (the manager unreachable, for instance) leaves it in place on
purpose, so a retry — within the same boot, or a later one — still has
something to enroll with. A token this script itself cannot even decode makes
the container exit before anything is written:

```text
# wazuh-agent/agent.env
WAZUH_ENROLLMENT_TOKEN=eyJ2ZXIiOjEs...
```

```text
ERROR: WAZUH_ENROLLMENT_TOKEN was refused by the token decoder:
wazuh-agentd: invalid enrollment token: malformed token.
```

Restarting or recreating the container on the same `/var/ossec/etc` volume
after a successful enrollment does nothing further: the token is not read again,
and the agent keeps its `client.keys` and its trust anchor. While `client.keys`
is still empty, every start writes `<endpoint>` from the token and stages the
token again, unless an `ossec.conf` is mounted, so a new token takes effect
without removing the volume.

**Verifying the manager**

With no `<ssl>` configuration and no enrollment token, the agent does **not**
verify the manager's TLS certificate: it resolves `verification_mode` to `none`,
connects to whatever answers on the endpoint — including a manager presenting a
self-signed certificate — and logs on every connection:

```text
wazuh-agentd:https-client: WARNING: TLS verification is DISABLED (verification_mode=none).
```

The container says so at start as well. Verifying the manager means giving the
agent the CA that signs it:

```yaml
environment:
  - WAZUH_MANAGER_ENDPOINT=wazuh.manager:1517/wazuh-manager/
  - WAZUH_MANAGER_CA=/etc/ssl/wazuh/root-ca.pem
volumes:
  - ./root-ca.pem:/etc/ssl/wazuh/root-ca.pem:ro
```

For a manager deployed from this repository that CA is
`single-node/config/root-ca/certs/root-ca.pem` (or the `multi-node` one), the same
root CA the rest of the deployment uses. For any other manager, ask whoever runs
it for the CA that signs the certificate on its `1517` listener.

The CA may also be dropped at `/var/ossec/etc/certs/manager-ca.pem` instead of
being named, in which case the variable is not needed. That is what makes it
mountable through `/wazuh-config-mount` the same way a whole `ossec.conf` is: a
file mounted at `/wazuh-config-mount/etc/certs/manager-ca.pem` is copied there
on start. Deliberately not `root-ca.pem`: that name is reserved for the trust
anchor a token enrollment writes, and the two must never collide — see
[Enrolling with a token](#enrolling-with-a-token).

Whichever way it arrives, the file is copied into `/var/ossec/etc/certs/` and given
to the agent user. `wazuh-agentd` opens it after dropping privileges, so a bind
mount carrying the host's own ownership and mode is regularly unreadable to it;
copying it is what removes that from the deployment's concerns.

**Variable Descriptions (TLS):**

- `WAZUH_AGENT_SSL_VERIFICATION`: How strictly the manager certificate is verified, written to `<agent><ssl><verification_mode>`. `SSL_VERIFICATION`, the installer's name for it, is accepted as an alias. Optional — see the table below for what it defaults to.
- `WAZUH_AGENT_SSL_CERT` / `WAZUH_AGENT_SSL_KEY`: Client (mTLS) certificate and its private key, written to `<agent><ssl><certificate>` and `<key>`. Both or neither. Only needed by a manager configured with `<remote><https><ca>`, which asks agents for a certificate of their own; the shipped manager configuration does not.

| `WAZUH_AGENT_SSL_VERIFICATION` | Trust anchor | Checks the hostname | Needs a CA |
| - | - | - | - |
| unset, no CA given | No verification (`none`), or the token's trust anchor (`full`) after a token enrollment | No / Yes | — |
| unset, CA given | The given CA | No | — |
| `certificate` | The given CA | No | Yes |
| `full` | The given CA | Yes | Yes |
| `system` | Operating system trust store | Yes | Must not be given |
| `none` | No verification | No | — |

A CA with no verification mode stated means `certificate`, which verifies the
certificate chain but not the hostname. That is what lets an agent reach a manager
through a name the certificate does not carry — a load balancer, or the
`multi-node` NGINX entry point, where each cluster node answers with its own
certificate. Use `full` only when the manager certificate names the very host the
endpoint dials.

The container refuses to start on the combinations the agent itself rejects, so
they surface at start instead of as a connection that never succeeds: `system`
together with a CA, `certificate` or `full` without one, and a client certificate
without its key.

`host` is an IPv4 literal, a hostname, or a bracketed IPv6 literal. An IPv6
literal must be bracketed whenever a port follows it, as in `[fd00::1]:1517`, and
may carry a zone id naming the outgoing interface:

```yaml
environment:
  - WAZUH_MANAGER_ENDPOINT=[fe80::1%25eth0]:1517/wazuh-manager/
```

The `%` separating the zone id is percent-encoded as `%25`, which is what makes
the endpoint a valid URL. The container also accepts the plain `fe80::1%eth0`
form the system itself reports, encoding it on start and logging that it did so.

### Setting the connection without a token

`WAZUH_MANAGER_ENDPOINT`/`WAZUH_MANAGER_SERVER` configure `<endpoint>` on their
own, with no enrollment involved — for an agent that already has `client.keys`
and a trust anchor of its own (mounted, or restored from a previous container's
`/var/ossec/etc` volume) and just needs to be told where to connect. They are
refused alongside `WAZUH_ENROLLMENT_TOKEN`, which already carries the address.

**Setting the connection with separate address and port:**

The connection may also be given as an address and a port instead of one value:

```yaml
environment:
  - WAZUH_MANAGER_SERVER=wazuh.manager
  - WAZUH_MANAGER_PORT=1517
  - WAZUH_AGENT_NAME=my-agent
```

- `WAZUH_MANAGER_SERVER`: Address of the Wazuh Manager. Becomes the host of `<endpoint>`.
- `WAZUH_MANAGER_PORT`: Manager HTTPS port. Defaults to `1517`, and must match the manager `<remote><https><port>`. Becomes the port of `<endpoint>`.

Whichever form is used, `<agent><manager><endpoint>` is the only configuration written. It is always written in full, as `host:port/prefix`, with the defaults spelled out rather than left for the agent to infer.

`WAZUH_MANAGER_ENDPOINT` takes precedence over both. When it is set, they are not
read at all, not even to supply a component it left out: an endpoint without a
port falls back to `1517`, never to `WAZUH_MANAGER_PORT`. The container logs a
warning when both forms are set at once.

One of `WAZUH_ENROLLMENT_TOKEN`, `WAZUH_MANAGER_ENDPOINT` or `WAZUH_MANAGER_SERVER`
is required. With none of them, the container has no manager to connect to, so it
logs the reason and exits instead of starting an agent that could only retry
against a placeholder. The one case where all three may be omitted is a
deployment mounting its own `ossec.conf` at
`/wazuh-config-mount/etc/ossec.conf`, which already carries a manager of its own.

**Variables that are not supported:**

| Variable | Replaced by |
| - | - |
| `WAZUH_REGISTRATION_SERVER` | The manager variables, enrollment reuses the agent connection |
| `WAZUH_REGISTRATION_PORT` | The manager variables, enrollment reuses the agent connection |
| `WAZUH_REGISTRATION_PASSWORD` | `WAZUH_ENROLLMENT_TOKEN` — there is no password-based enrollment |

None of these configure anything, and the container logs a warning when one is
set. In 4.x, the first two pointed enrollment at `authd` separately. A 5.x agent
enrolls through the manager connection it already has,
so `<enrollment>` carries neither an address nor a port of its own. The token
replaces the third for the same reason a 5.x manager only ever accepts a token:
there is no manager version this password would still work against.

---

## Overriding Configuration Files with Environment Variables

**Wazuh indexer.** Any environment variable whose name is an `opensearch.yml` key, in lowercase with its dots, is passed to the indexer as that setting. The Compose files use this for `network.host`, `node.name`, `discovery.seed_hosts` and the rest of the node settings:

```yaml
environment:
  - discovery.seed_hosts=wazuh.indexer
  - OPENSEARCH_JAVA_OPTS=-Xms${INDEXER_HEAP_SIZE:-2g} -Xmx${INDEXER_HEAP_SIZE:-2g}
```

**Wazuh dashboard.** Only the settings below are read from the environment. On every start the container writes to `opensearch_dashboards.yml` the settings whose variable is set, and leaves the rest of the file as it is, so a value in a mounted `opensearch_dashboards.yml` is kept unless its variable is set. The defaults in brackets are the values of the file the image ships. `OPENSEARCH_SSL_VERIFICATION_MODE` is the exception: it is written on every start, `full` when it is not set (see [Dashboard verification of the indexer](../security.md#dashboard-verification-of-the-indexer)). Any other variable is ignored.

| Variable | Setting |
| --- | --- |
| `SERVER_HOST`, `SERVER_PORT` | `server.host`, `server.port` (defaults: `0.0.0.0`, `443`) |
| `SERVER_SSL_ENABLED`, `SERVER_SSL_KEY`, `SERVER_SSL_CERTIFICATE` | `server.ssl.enabled`, `server.ssl.key`, `server.ssl.certificate` |
| `OPENSEARCH_HOSTS` | `opensearch.hosts` |
| `OPENSEARCH_SSL_VERIFICATION_MODE`, `OPENSEARCH_SSL_CERTIFICATE_AUTHORITIES` | `opensearch.ssl.verificationMode`, `opensearch.ssl.certificateAuthorities` |
| `OPENSEARCH_REQUEST_HEADERS_ALLOWLIST` | `opensearch.requestHeadersAllowlist` |
| `OPENSEARCH_SECURITY_MULTITENANCY_ENABLED`, `OPENSEARCH_SECURITY_READONLY_MODE_ROLES` | `opensearch_security.multitenancy.enabled`, `opensearch_security.readonly_mode.roles` |
| `OPENSEARCH_SECURITY_COOKIE_TTL`, `OPENSEARCH_SECURITY_SESSION_TTL`, `OPENSEARCH_SECURITY_SESSION_KEEPALIVE` | `opensearch_security.cookie.ttl`, `opensearch_security.session.ttl`, `opensearch_security.session.keepalive` |
| `UI_SETTINGS_OVERRIDES_DEFAULT_ROUTE` | `uiSettings.overrides.defaultRoute` |
| `WAZUH_API_URL`, `API_PORT`, `API_USERNAME`, `RUN_AS`, `WAZUH_API_CA` | `wazuh_core.hosts.default`: `url`, `port`, `username`, `run_as`, `ca` (defaults: `https://localhost`, `55000`, `wazuh-internal-client`, `true`, `/usr/share/wazuh-dashboard/config/certs/manager-ca.pem`). Other `wazuh_core.hosts` entries are not changed. |

`OPENSEARCH_SSL_VERIFICATION_MODE` defaults to `full`: the dashboard checks the certificate chain and that every host in `OPENSEARCH_HOSTS` is named in the certificate that indexer presents. `certificate` checks the chain only. See [Dashboard verification of the indexer](../security.md#dashboard-verification-of-the-indexer).

---
