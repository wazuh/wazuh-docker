# Configuration files

### 1. Wazuh Manager Configuration

* **`wazuh-manager.conf`**: The main configuration file for the Wazuh manager. It controls rules, decoders, agent enrollment, active responses, clustering, and more.
    * **Customization**: Mount a custom `wazuh-manager.conf` or specific configuration snippets (e.g., local rules in `local_rules.xml`) into the manager container under `/wazuh-config-mount/`. Its content is copied over the manager on every start: its `etc/` subdirectory over the configuration directory `/etc/wazuh-manager`, everything else over `/var/wazuh-manager`. For example, `/etc/wazuh-manager/wazuh-manager.conf` is replaced by a file mounted at `/wazuh-config-mount/etc/wazuh-manager.conf`.

### 2. Wazuh Indexer Configuration

* **`opensearch.yml`**: The primary configuration file for OpenSearch. Controls cluster settings, network binding, path settings, discovery, memory allocation, etc.
    * **Customization**: Mount a custom `opensearch.yml` into the indexer container(s) at `/usr/share/wazuh-indexer/config/opensearch.yml`. The file must be owned by `root`, with group `101` (`wazuh-indexer`) and mode `0640`; see the note below.
* **JVM Settings (`jvm.options`)**: Manages Java Virtual Machine settings, especially heap size (`-Xms`, `-Xmx`). Critical for performance and stability.
    * **Customization**: Mount a custom `jvm.options` file or set `OPENSEARCH_JAVA_OPTS` environment variable.
* **`wazuh-indexer-setup/setup.yml`**: Overrides the settings of the index templates the indexer creates (shards, replicas, refresh interval, codec, translog durability) and selects an editable copy of a default ISM policy. The image ships it at `/usr/share/wazuh-indexer/config/wazuh-indexer-setup/setup.yml` with every key commented out, so it changes nothing until you set a key. The keys and their valid values are listed in the file itself and in the Setup plugin [Customization](https://github.com/wazuh/wazuh-indexer-plugins/blob/v5.0.4/docs/ref/modules/setup/customization.md) reference.
    * **Customization**: Mount your own `setup.yml` over the one in the image. Mount the file, not the directory, so the README and the policy copies of the image stay in place. In `multi-node`, mount the same file on the three indexers: the node elected cluster manager applies it, and any of them can be elected.
        ```bash
        sudo mkdir -p config/wazuh_indexer_setup
        sudo tee config/wazuh_indexer_setup/setup.yml > /dev/null <<'EOF'
        templates.streams.events.settings.index.number_of_shards: 3
        templates.streams.events.settings.index.auto_expand_replicas: "0-2"
        EOF
        sudo chown 0:101 config/wazuh_indexer_setup/setup.yml
        sudo chmod 640 config/wazuh_indexer_setup/setup.yml
        ```
        Add the mount to each indexer service (`wazuh.indexer` in `single-node`; `wazuh1.indexer`, `wazuh2.indexer` and `wazuh3.indexer` in `multi-node`):
        ```yaml
            volumes:
              - type: bind
                source: ./config/wazuh_indexer_setup/setup.yml
                target: /usr/share/wazuh-indexer/config/wazuh-indexer-setup/setup.yml
                read_only: true
                bind:
                  create_host_path: false
        ```
        `create_host_path: false` makes `docker compose up` fail if the file is missing. With the short syntax, Docker would create a directory in its place, and the indexer would refuse it.

        To replace a default ISM policy, set `policies.<policy-id>.custom: true` in `setup.yml` and mount your `<policy-id>.json` the same way, at `/usr/share/wazuh-indexer/config/wazuh-indexer-setup/<policy-id>.json`, with the same owner and mode.
    * **When changes take effect**: The file is read when a node that has just started is elected cluster manager. Mount it before the first start. To apply a later change, restart the indexer; in `multi-node`, restart the three indexers, since restarting a node that is not the elected cluster manager changes nothing:
        ```bash
        docker compose restart wazuh1.indexer wazuh2.indexer wazuh3.indexer
        ```
        Changes reach only indices created afterwards. A data stream takes them at its next rollover, and existing indices keep their settings.
    * **Checking the result**: An invalid file does not stop the indexer and the container is still reported healthy, but no index template or index is created. Check the setup status and the template:
        ```bash
        ADMIN_PASSWORD=$(sudo sed -n 's/^WAZUH_INDEXER_ADMIN_PASSWORD=//p' config/credentials/indexer.env)
        docker compose exec -T wazuh.indexer curl -sk -u "admin:$ADMIN_PASSWORD" 'https://localhost:9200/.wazuh-setup-status/_doc/setup-status?filter_path=_source'
        docker compose exec -T wazuh.indexer curl -sk -u "admin:$ADMIN_PASSWORD" 'https://localhost:9200/_index_template/wazuh-events-v5-security-template?filter_path=**.number_of_shards'
        docker compose logs wazuh.indexer | grep -E 'Setup configuration file|Setup initialization failed'
        ```
        Use the name of your indexer service (`wazuh1.indexer` in `multi-node`). The error line names the key or the file that is wrong.

### 3. Wazuh Dashboard (OpenSearch Dashboards) Configuration

* **`opensearch_dashboards.yml`**: The main configuration file for OpenSearch Dashboards. Controls server host/port, OpenSearch connection URL, SSL settings, and Wazuh plugin settings.
    * **Customization**: Mount a custom `opensearch_dashboards.yml` into the dashboard container at `/usr/share/wazuh-dashboard/config/opensearch_dashboards.yml`. The file must be owned by `root`, with group `101` (`wazuh-dashboard`) and mode `0640`; see the note below. There is no `wazuh.yml` in 5.x: the Wazuh plugin settings are in `opensearch_dashboards.yml`.
* **Wazuh Plugin Settings**: The Wazuh plugin for the dashboard has its own configuration, within `opensearch_dashboards.yml` (`wazuh_core.hosts`). The Wazuh API URL comes from `WAZUH_API_URL`; the password of `wazuh-internal-client` is kept in the keystore (see [Credentials](../credentials.md)).
* **`opensearch_dashboards.keystore`**: Secure storage for the dashboard secrets, located at `/usr/share/wazuh-dashboard/config/opensearch_dashboards.keystore`. The image is shipped without a keystore. On the first start, the dashboard's credentials resolver creates it, stores the passwords of `kibanaserver` and `wazuh-internal-client` (see [Credentials](../credentials.md)), and generates a random `wazuh_ai_assistant.encryptionKey`, which the AI assistant uses to encrypt its data.
    * **Customization**: To set your own key, add it through the keystore tool inside the dashboard container and restart the service:
        ```bash
        printf '%s' '<your-encryption-key>' | docker compose exec -T -e OSD_PATH_CONF=/usr/share/wazuh-dashboard/config wazuh.dashboard \
          /usr/share/wazuh-dashboard/bin/opensearch-dashboards-keystore add --allow-root -f --stdin wazuh_ai_assistant.encryptionKey
        docker compose restart wazuh.dashboard
        ```
    * **Important**: The keystore is created only when it does not already exist, so the encryption key stays stable across restarts as long as the `/usr/share/wazuh-dashboard/config` volume is kept. If the keystore is deleted, the next start creates a new one with a new key, and any data encrypted with the previous one becomes unreadable.

> **note**: The Wazuh indexer and the Wazuh dashboard only use a configuration file that is owned by `root` and is not writable by its group or by others; any other file is reported as `UNSAFE <path>: <reason>` and the start fails. The dashboard also stops with an `UNSAFE` line when its group, `wazuh-dashboard` (`101`), cannot read `opensearch_dashboards.yml` or one of the certificates it uses, as with a file copied out of the container with `sudo docker compose cp`, which lands as `0:0` and `0640`. A file created by a regular user on the host is owned by that user, so prepare it with `sudo` before mounting it:
>
> ```bash
> sudo chown 0:101 opensearch_dashboards.yml
> sudo chmod 640 opensearch_dashboards.yml
> ```
>
> Edit it afterwards with `sudo` as well. On every start the container writes into the same file the settings whose environment variable is set, keeping its owner and mode; the rest of the file is kept (see [Environment Variables](environment-variables.md#overriding-configuration-files-with-environment-variables)).

## Applying Configuration Changes

1.  **Modify `docker-compose.yml`**:
    * For changes to environment variables, port mappings, or volume mounts.
    * After changes, you typically need to stop and restart the containers:
        ```bash
        docker compose down
        docker compose up -d
        ```

<<<<<<< HEAD
Consult the official Wazuh documentation for version 5.1.0 for detailed information on all possible configuration parameters for each component.
=======
Consult the official Wazuh documentation for version 5.0.4 for detailed information on all possible configuration parameters for each component.
>>>>>>> 046d6792b78de15f2827b35286a0879d09bd0260

## Persistence configuration

When customizing your Wazuh Docker deployment, certain files and directories must be persisted to retain your changes across container restarts and recreations. This is critical for maintaining custom configurations, user credentials, and security settings.


### Volumes and Bind Mounts

Docker volumes allow you to persist data outside of container lifecycles. When a container is removed or recreated, data stored in volumes remains intact. This is essential for maintaining configuration files, user data, and other persistent state. While, bind mounts allow you to mount a file or directory from the host into the container.

To persist files or directories in your Wazuh deployment, you can mount them as volumes or bind mounts in your `docker-compose.yml` file.

> **Important**: Ensure that files exist on the host before starting the containers. If the file doesn't exist, Docker will create a directory instead, which may cause startup failures.

### Wazuh manager agent listener certificate

`certs/remoted.pem` and `certs/remoted-key.pem` are the pair the manager presents on `1517`, to both the agent listener and agent enrollment. The `docker-compose.yml` files bind-mount them from the host, out of the certificates `wazuh-certs-tool.sh` issues for the node:

```yaml
      - ./config/wazuh_manager/certs/wazuh.manager-remoted.pem:/etc/wazuh-manager/certs/remoted.pem
      - ./config/wazuh_manager/certs/wazuh.manager-remoted-key.pem:/etc/wazuh-manager/certs/remoted-key.pem
```

In multi-node the same two lines appear on `wazuh.master` and `wazuh.worker`, each with its own node's pair.

`certs/apid.pem` and `certs/apid-key.pem` are the pair the Server API presents on `55000`, mounted the same way:

```yaml
      - ./config/wazuh_manager/certs/wazuh.manager-apid.pem:/etc/wazuh-manager/certs/apid.pem
      - ./config/wazuh_manager/certs/wazuh.manager-apid-key.pem:/etc/wazuh-manager/certs/apid-key.pem
```

In multi-node they appear on `wazuh.master` and `wazuh.worker`, each with its own node's pair: the manager's credential resolver checks the `remoted` and `apid` pairs on every node before the daemons start, and the manager does not start without them.

**These files have to exist on the host before the containers start.** Docker creates a directory in place of a missing bind-mount source. On a first start, the resolver refuses it and the container restarts in a loop, for example with a missing `apid.pem`:

```
ERROR: the manager Server API certificate is missing or unreadable: /etc/wazuh-manager/certs/apid.pem
...
UNSAFE /etc/wazuh-manager/certs/apid.pem: not a regular file
credentials: the manager cannot start until the problems above are solved;
```

When the `wazuh_etc` volume already holds the file, Docker does not create the container at all:

```
error mounting "…/wazuh.manager-apid.pem" to rootfs at "/etc/wazuh-manager/certs/apid.pem": … not a directory: Are you trying to mount a directory onto a file (or vice-versa)?
```

Because the pair lives on the host, it is not affected by `docker compose down -v`, and rotating it means issuing a new one and restarting the manager. A new pair does not break enrolled agents as long as it is signed by the same root CA, which is what agents verify. See [Security](../security.md) for rotation and for the certificate's contents.

### Wazuh manager detection content

The `docker-compose.yml` files mount a named volume on `/var/wazuh-manager/data` (`wazuh_data` in single-node; `master-wazuh-data` and `worker-wazuh-data` in multi-node). That directory holds the detection content the manager downloads from the indexer after it starts — the ruleset, the IOC store and the engine state — together with the GeoIP databases and the timezone database.

Without the volume the content lives only in the container's writable layer, so recreating the container discards it and the manager comes back with no decoders until it has downloaded everything again.

Part of what lives under `data` ships in the image and is owned by it, not by the manager: `data/tzdb`, `data/store/schema` and `data/store/enrichment`. A volume is filled from the image only when it is created, so those three are listed in `PERMANENT_DATA_EXCP` (`build-docker-images/wazuh-manager/config/permanent_data.env`) and the container refreshes them from the image on every start. Without that, an upgraded deployment would keep serving the content of whichever image first created the volume. Anything written into those three paths is replaced on the next start; custom content belongs elsewhere.

A release that adds content under `data` has to declare it in the same list, or it will never reach a deployment that upgrades onto an existing volume. The manager image build fails if it finds content under `data` that is in neither that list nor the set of paths the manager rewrites itself (`data/mmdb` and `data/store/geo`).

Removing the volume (for example, with `docker compose down -v`) is not destructive: the manager downloads the content again on the next start, which takes a few minutes.

### Wazuh manager internal options

`/etc/wazuh-manager/wazuh-manager-internal-options.conf` holds only your overrides of the manager internal options (`module.option=value`); the defaults are compiled into the manager. It lives on the `etc` volume (`wazuh_etc` in single-node; `master-wazuh-etc` and `worker-wazuh-etc` in multi-node), so an override survives restarts and upgrades, and the container never replaces it with the copy in the image. Removing the volume resets it to the empty file the image ships.

### Wazuh Dashboard keystore

The `docker-compose.yml` files mount the named volume `wazuh-dashboard-config` on `/usr/share/wazuh-dashboard/config`, which is where `opensearch_dashboards.keystore` is stored. Keeping this volume preserves the `wazuh_ai_assistant.encryptionKey` generated on the first start.

Removing the volume (for example, with `docker compose down -v`) deletes the keystore. The next start creates a new one with a different encryption key, and data encrypted by the AI assistant with the previous key can no longer be decrypted.

For more information on Docker volumes and bind mounts, refer to the official Docker documentation:
- [Use volumes](https://docs.docker.com/storage/volumes/)
- [Bind mounts](https://docs.docker.com/storage/bind-mounts/)
