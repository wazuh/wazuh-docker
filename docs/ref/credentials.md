# Credentials

The Wazuh images ship no passwords. Every deployment gets its own: they are
generated once, before the first start, by
`tools/utils/deployment/credentials-conf.sh`. Each component receives only the
ones it needs, as a Compose secret. On its first start, each component
stores what it received: the indexer in its security configuration, the manager
in its Wazuh API user database and keystore, the dashboard in its keystore. From
then on, the stored values are the ones that count.

## Table of Contents

- [The accounts](#the-accounts)
- [Creating the credentials](#creating-the-credentials)
- [How the passwords reach the containers](#how-the-passwords-reach-the-containers)
- [What the first start does](#what-the-first-start-does)
- [Changing a password later](#changing-a-password-later)
- [Multi-node deployments](#multi-node-deployments)
- [Password rules](#password-rules)
- [Checking that no default is left](#checking-that-no-default-is-left)
- [Notes](#notes)

## The accounts

| Account | Key | In | Used by |
| - | - | - | - |
| `admin` | `WAZUH_INDEXER_ADMIN_PASSWORD` | `indexer.env` | People: administrator of the indexer, and **the account to log into the Wazuh dashboard with** |
| `kibanaserver` | `WAZUH_INDEXER_KIBANASERVER_PASSWORD` | `indexer.env`, `dashboard.env` | The dashboard, to authenticate to the indexer |
| `wazuh-manager` | `WAZUH_INDEXER_MANAGER_PASSWORD` | `indexer.env`, `manager.env` | The manager, to write events and read state in the indexer |
| `wazuh` | `WAZUH_MANAGER_API_PASSWORD` | `manager.env` | People and automation: superuser of the Wazuh API, for example to mint agent enrollment tokens |
| `wazuh-internal-client` | `WAZUH_MANAGER_WUI_PASSWORD` | `manager.env`, `dashboard.env` | The dashboard, to call the Wazuh API on behalf of the logged-in user |

The files are `config/credentials/<file>` under `single-node/` or `multi-node/`.
The first three accounts live in the indexer, and the last two in the manager's
Wazuh API. In 4.x, the Wazuh API account the dashboard uses was named
`wazuh-wui`. The OpenSearch demo accounts (`kibanaro`, `logstash`, `readall`,
`snapshotrestore`, `anomalyadmin`) are not part of a Wazuh deployment and are
not in the image.

## Creating the credentials

Run it from `single-node/` or `multi-node/`, after the certificates and before
the first `docker compose up`. It generates and checks the passwords with the
rule the Wazuh packages apply (`build-docker-images/shared/password-policy.sh`),
so it needs nothing besides this checkout:

```bash
sudo bash ../tools/utils/deployment/credentials-conf.sh
```

```text
WAZUH_INDEXER_ADMIN_PASSWORD: generated
WAZUH_INDEXER_KIBANASERVER_PASSWORD: generated
WAZUH_INDEXER_MANAGER_PASSWORD: generated
WAZUH_MANAGER_API_PASSWORD: generated
WAZUH_MANAGER_WUI_PASSWORD: generated
Credentials written to ./config/credentials: indexer.env, manager.env, dashboard.env
Log in to the Wazuh dashboard as 'admin'. Read its password with:
  grep '^WAZUH_INDEXER_ADMIN_PASSWORD=' ./config/credentials/indexer.env | cut -d= -f2-
```

- **Why `sudo`:** `certificates-conf.sh` creates `config/` as root. The files are
  still given to the user who ran `sudo`, with `0700` on the directory and
  `0600` on each file, so `docker compose` can read them without root.
- **Your own values:** to set a password instead of generating it, give its key
  in the environment. The value is validated against the
  [password rules](#password-rules), and nothing is written if any value fails:

  ```bash
  sudo WAZUH_INDEXER_ADMIN_PASSWORD='<password>' bash ../tools/utils/deployment/credentials-conf.sh
  ```

- **No overwrite:** the script never replaces existing files. `--force` replaces
  them, and is only for a deployment that has never been started.
- **If you skip this step:** the containers do not start, and Docker names the
  file that is missing:

  ```text
  level=warning msg="secret file single-node_manager_credentials does not exist"
  Error response from daemon: invalid mount config for type "bind": bind source path does not exist: /.../single-node/config/credentials/manager.env
  ```

## How the passwords reach the containers

The Compose files mount each component's file as the secret `wazuh-credentials`:

```yaml
secrets:
  manager_credentials:
    file: ./config/credentials/manager.env

services:
  wazuh.manager:
    secrets:
      - source: manager_credentials
        target: wazuh-credentials
```

At every start, the container reads `/run/secrets/wazuh-credentials` as root and
exports its `WAZUH_*` keys to the component's credential resolver, which takes
the environment first. Once the component has stored the values, they are
removed from the environment, before the service starts under its own user. The
passwords are therefore not in the service's environment, and `docker inspect`
does not show them. They are still on disk in two places: the secret stays
mounted at `/run/secrets/wazuh-credentials` for the life of the container, and
each component's resolver publishes the passwords it owns in
`export/credentials.env` of its configuration directory, readable by root only:
`/usr/share/wazuh-indexer/config/export/credentials.env` in the Wazuh indexer
(in the container filesystem, not in a volume; it includes the `admin`
password) and `/etc/wazuh-manager/export/credentials.env` (the `wazuh_etc`
volume) in the Wazuh manager master. A worker publishes only `ca.pem`.

- **Another path:** set `WAZUH_CREDENTIALS_FILE` to mount the file elsewhere.
  The container then refuses to start if the file is missing.
- **Environment variables:** the keys can still be given in the environment,
  for example with `env_file`. The environment takes precedence over the file,
  key by key.
- **Changes to the file:** a running container keeps seeing the file as it was
  when the container was created. Recreate it (`docker compose up -d
  --force-recreate <service>`) for it to see an edited file. This only matters
  when the values are read again: see
  [What the first start does](#what-the-first-start-does).
- **Start as root:** the containers resolve the credentials as root and then
  run the service under its own user. Started as another user (`user:` in
  Compose, `runAsUser` in Kubernetes), the indexer and dashboard containers stop
  with `credentials: this container has to start as root`.
- **Capabilities:** the file keeps the owner and the `0600` mode it has on the
  host, and root reads it through Docker's default capabilities. A service
  started with `cap_drop: [ALL]` cannot read it, and stops with
  `credentials: cannot read /run/secrets/wazuh-credentials: it has to be a
  regular file that root can read`.

## What the first start does

On its first start, each component takes the keys from its env file, validates
them and stores them:

- **Indexer:** writes the password digests into its security configuration, and
  loads them into the cluster.
- **Manager:** creates the Wazuh API user database, and stores the indexer
  password in its keystore. A cluster worker only stores the indexer password:
  the Wazuh API runs on the master, so the worker has no user database.
- **Dashboard:** stores both of its passwords in its keystore.

Later starts, restarts and recreated containers keep what was stored, and the
env files are not read again for those values. The stores are on the
deployment's named volumes, so recreating the containers without `-v` keeps
them.

If a key is missing or does not meet the rules, the container stops before its
service starts, and names the key. It never prints the value:

```text
credentials: MISSING WAZUH_INDEXER_ADMIN_PASSWORD
credentials: create the deployment credentials with tools/utils/deployment/credentials-conf.sh
```

Fix `config/credentials/<file>.env` and recreate the container, so that it sees the edited file: `docker compose up -d --force-recreate <service>`.

## Changing a password later

**Editing a value in `config/credentials/*.env` after the first start changes
nothing.** Use `password-tool.sh` instead. It changes the account on the running
deployment, then prints the commands that apply the new value everywhere else it
is used. Run it from the directory of `docker-compose.yml`:

```bash
docker compose exec wazuh.indexer /password-tool.sh --user kibanaserver
docker compose exec wazuh.manager /password-tool.sh --user wazuh-internal-client
```

`--all` changes every account of that component. On the manager, each account
is changed on its own: if one of them fails, the tool still prints the accounts
it did change, with their commands, and exits with code 1. Run
`--user <account>` again for the one that failed. To choose the password
yourself, pass it on standard input:

```bash
printf '%s\n' '<password>' | docker compose exec -T wazuh.indexer /password-tool.sh --user admin --stdin
```

The printed commands have to be run, because the components that consume an
account keep the value they stored. For `kibanaserver`, for example, they
update both env files, write the new password into the dashboard keystore and
restart the dashboard:

```text
  kibanaserver:
    { printf 'New kibanaserver password: '; stty -echo; IFS= read -r WAZUH_NEW_PASSWORD; stty echo; echo
    sed -i -e '/^WAZUH_INDEXER_KIBANASERVER_PASSWORD=/d' -e '$a\' config/credentials/indexer.env && printf 'WAZUH_INDEXER_KIBANASERVER_PASSWORD=%s\n' "$WAZUH_NEW_PASSWORD" >> config/credentials/indexer.env
    sed -i -e '/^WAZUH_INDEXER_KIBANASERVER_PASSWORD=/d' -e '$a\' config/credentials/dashboard.env && printf 'WAZUH_INDEXER_KIBANASERVER_PASSWORD=%s\n' "$WAZUH_NEW_PASSWORD" >> config/credentials/dashboard.env
    printf '%s' "$WAZUH_NEW_PASSWORD" | docker compose exec -T -e OSD_PATH_CONF=/usr/share/wazuh-dashboard/config wazuh.dashboard /usr/share/wazuh-dashboard/bin/opensearch-dashboards-keystore add --allow-root -f --stdin opensearch.password
    docker compose restart wazuh.dashboard
    unset WAZUH_NEW_PASSWORD; }
```

The first line of each block asks for the new password, the one the tool has
just shown, without echoing it. The other lines take it from
`WAZUH_NEW_PASSWORD`, so the password is not written to the shell history and
no command receives it as an argument, which would show it in the process list.
Paste each block whole, from `{` to `}`, in one shell session: the braces make
the shell read the whole block before it asks for the password. Without them, a
terminal that does not use bracketed paste would hand the following lines to
`read` as the password, and the password typed next would run as a command.

| Account | Consumer updated by the printed commands |
| - | - |
| `admin`, `wazuh` | None: only the env file |
| `kibanaserver` | Dashboard keystore, `opensearch.password` |
| `wazuh-manager` | Manager keystore, `indexer` / `password` |
| `wazuh-internal-client` | Dashboard keystore, `wazuh_core.hosts.default.password` |

For `wazuh-manager`, the commands stop the manager, write its keystore from a
one-off container on the manager's volumes, and start it again:

```text
  wazuh-manager:
    { printf 'New wazuh-manager password: '; stty -echo; IFS= read -r WAZUH_NEW_PASSWORD; stty echo; echo
    sed -i -e '/^WAZUH_INDEXER_MANAGER_PASSWORD=/d' -e '$a\' config/credentials/indexer.env && printf 'WAZUH_INDEXER_MANAGER_PASSWORD=%s\n' "$WAZUH_NEW_PASSWORD" >> config/credentials/indexer.env
    sed -i -e '/^WAZUH_INDEXER_MANAGER_PASSWORD=/d' -e '$a\' config/credentials/manager.env && printf 'WAZUH_INDEXER_MANAGER_PASSWORD=%s\n' "$WAZUH_NEW_PASSWORD" >> config/credentials/manager.env
    docker compose stop wazuh.manager
    printf '%s' "$WAZUH_NEW_PASSWORD" | docker compose run --rm -T --no-deps --entrypoint /var/wazuh-manager/bin/wazuh-manager-keystore wazuh.manager -f indexer -k password
    docker compose start wazuh.manager
    unset WAZUH_NEW_PASSWORD; }
```

The running manager keeps its keystore database open, and a write into it while
it runs can fail with `While lock file: queue/keystore/LOCK: Resource
temporarily unavailable`. The manager would then keep the old password. The
indexer accepts that password until it drops it from its authentication cache,
and from then on the manager logs `Unauthorized - Check indexer credentials`.
If the keystore command does not exit with 0, run it again before starting the
manager. In multi-node, run the three manager lines for `wazuh.master` and then
for `wazuh.worker`, inside the same block.

The manager's tool refuses to run before the manager's first start. It would
otherwise create the Wazuh API user database itself, and the first start would
then keep that database instead of the passwords in `manager.env`.

## Multi-node deployments

- **Indexer:** the three indexer nodes share `indexer.env`. Each writes the same
  passwords on its first start, so it does not matter which node initializes the
  cluster's security configuration. The indexer accounts are cluster-wide:
  change them on `wazuh1.indexer`, the node that mounts the admin certificate.
- **Manager:** only `wazuh.master` has a Wazuh API user database, so the API
  passwords are changed there alone:

  ```bash
  docker compose exec wazuh.master /password-tool.sh --user wazuh-internal-client
  ```

  `wazuh.worker` has no database, and its `password-tool.sh` refuses to run. If
  it is promoted to master, it creates the database from `manager.env` when its
  container is recreated. That is why the printed `sed` commands have to be run:
  they keep `manager.env` in line with the master.

- **The printed commands** use the single-node service names. In multi-node, the
  manager keystore commands of the indexer's tool (`wazuh-manager` account) have
  to be run on `wazuh.master` and on `wazuh.worker`.

## Password rules

These are the rules the Wazuh packages apply. `credentials-conf.sh`, both
`password-tool.sh` and the components at start refuse anything else:

- 12 to 64 characters, only from `A-Z a-z 0-9 . , _ + : @ % ^ = ~ -`;
- at least one lowercase letter, one uppercase letter, one digit and one symbol.

Generated passwords are 32 characters long.

## Checking that no default is left

```bash
cd single-node        # or multi-node
../tools/tests/check-default-credentials.sh
```

It asserts two things. The image carries none of the OpenSearch demo accounts.
No Wazuh indexer or Wazuh API account authenticates with its own username as its
password, on the published API and in the user database of every manager node.
A cluster worker without a user database passes, since it has no API accounts.

## Notes

- `config/credentials/*.env` is the record of the deployment's passwords, in
  clear text. The directory is in `.gitignore`: keep it out of your commits,
  back it up with the certificates, and restrict access to it.
- The containers get the files as secrets, not as environment variables, and
  remove the keys from the environment once the values are stored. The
  resolvers still publish the passwords in `export/credentials.env`, readable by
  root only (see above). If you pass the keys in the environment instead, anyone
  who can run `docker inspect` on the host can read them.
- `docker compose down -v` removes the stores. The next start then takes the
  passwords from the env files again.
- The 4.x variable names work as aliases, in the environment only:
  `INDEXER_PASSWORD` on the manager, and `DASHBOARD_PASSWORD` and `API_PASSWORD`
  on the dashboard. `INDEXER_USERNAME` and `DASHBOARD_USERNAME` are ignored: the
  accounts are always `wazuh-manager` and `kibanaserver`.
- `/securityadmin.sh` on its own is a different thing. With no arguments, it
  uploads the whole security configuration of the image and replaces the one the
  cluster is running: internal users that are not in the image are deleted,
  custom role mappings are reverted, and every password is replaced by what the
  container's own `internal_users.yml` holds. That is the digests of the first
  start, which undoes any later rotation, or, in a recreated container, the
  placeholders the image ships, which no password matches. Use
  `password-tool.sh` to change a password.
