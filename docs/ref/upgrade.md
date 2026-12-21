# Upgrading Wazuh in Docker

An upgrade replaces the images and keeps everything else. The named volumes hold what each component stored on its first start: the indexer security configuration and data, the manager's Wazuh API user database, keystore, configuration and cluster key, and the dashboard keystore. The deployment directory holds the certificates and `config/credentials/*.env`, which are used as they are. None of them is created again, so do not run `certificates-conf.sh` or `credentials-conf.sh` for an upgrade.

These steps apply between 5.x releases. A 4.x deployment cannot be upgraded to 5.x: see [Migrating from Wazuh 4.x](migration.md).

## Between 5.x releases

1. **Stop the current deployment**:
   Stop and remove the existing containers.
   ```bash
   docker compose down
   ```

   > **Important**: Do not add the `-v` flag. It removes the named volumes, and with them the stored credentials, the indexer data and the dashboard keystore. The next start would take the passwords from `config/credentials/*.env` again and generate a new `wazuh_ai_assistant.encryptionKey`, which makes the data previously encrypted by the AI assistant unreadable.

2. **Update the image tags**:
   Edit your `docker-compose.yml` file and update the `image` field for all Wazuh services to the desired version.
   If the new release also changes `docker-compose.yml`, take the new file and apply your own changes to it again, rather than only changing the tags. For an upgrade from 5.0 to 5.1, see [From 5.0 to 5.1](#from-50-to-51) first.

   ### Single-node configuration
   Update the image tag for the following services in `single-node/docker-compose.yml`:
   - `wazuh.manager`
   - `wazuh.indexer`
   - `wazuh.dashboard`

<<<<<<< HEAD
   Example (update to 5.1.0):
=======
   Example (update to 5.0.4):
>>>>>>> 046d6792b78de15f2827b35286a0879d09bd0260

   ```yaml
   services:
     wazuh.manager:
<<<<<<< HEAD
       image: wazuh/wazuh-manager:5.1.0
       ...

     wazuh.indexer:
       image: wazuh/wazuh-indexer:5.1.0
       ...

     wazuh.dashboard:
       image: wazuh/wazuh-dashboard:5.1.0
=======
       image: wazuh/wazuh-manager:5.0.4
       ...

     wazuh.indexer:
       image: wazuh/wazuh-indexer:5.0.4
       ...

     wazuh.dashboard:
       image: wazuh/wazuh-dashboard:5.0.4
>>>>>>> 046d6792b78de15f2827b35286a0879d09bd0260
       ...
   ```

   ### Multi-node configuration
   Update the image tag for the following services in `multi-node/docker-compose.yml`:
   - `wazuh.master`
   - `wazuh.worker`
   - `wazuh1.indexer`, `wazuh2.indexer`, and `wazuh3.indexer`
   - `wazuh.dashboard`

<<<<<<< HEAD
   Example (update to 5.1.0):
=======
   Example (update to 5.0.4):
>>>>>>> 046d6792b78de15f2827b35286a0879d09bd0260

   ```yaml
   services:
     wazuh.master:
<<<<<<< HEAD
       image: wazuh/wazuh-manager:5.1.0
       ...

     wazuh.worker:
       image: wazuh/wazuh-manager:5.1.0
       ...

     wazuh1.indexer:
       image: wazuh/wazuh-indexer:5.1.0
       ...

     wazuh2.indexer:
       image: wazuh/wazuh-indexer:5.1.0
       ...

     wazuh3.indexer:
       image: wazuh/wazuh-indexer:5.1.0
       ...

     wazuh.dashboard:
       image: wazuh/wazuh-dashboard:5.1.0
=======
       image: wazuh/wazuh-manager:5.0.4
       ...

     wazuh.worker:
       image: wazuh/wazuh-manager:5.0.4
       ...

     wazuh1.indexer:
       image: wazuh/wazuh-indexer:5.0.4
       ...

     wazuh2.indexer:
       image: wazuh/wazuh-indexer:5.0.4
       ...

     wazuh3.indexer:
       image: wazuh/wazuh-indexer:5.0.4
       ...

     wazuh.dashboard:
       image: wazuh/wazuh-dashboard:5.0.4
>>>>>>> 046d6792b78de15f2827b35286a0879d09bd0260
       ...
   ```

3. **Start the updated deployment**:
   Start the containers again. Docker will automatically pull the new images.
   ```bash
   docker compose up -d
   ```

4. **Check the deployment**:
   ```bash
   docker compose ps
   ../tools/tests/check-default-credentials.sh
   ```
   Every service is `healthy` and the check passes. The accounts keep the passwords they had: see [Credentials](credentials.md).

## From 5.0 to 5.1

The 5.1 Compose files change two things that a 5.0 deployment has to account for when it takes them:

- **Agent enrollment token.** `wazuh-agent/docker-compose.yml` mounts `wazuh-agent/agent.env` as the `wazuh-credentials` secret, and Compose refuses to start the agent without that file. Create it before `docker compose up -d`, from `wazuh-agent/`. An agent that is already enrolled does not read the token again, so the file can be empty:

  ```bash
  (umask 077; : > agent.env)
  ```

  A token that you keep under `environment:` still works and takes precedence over the file.

- **Manager node names.** The manager nodes are named after their hosts: `WAZUH_NODE_NAME` is `wazuh-manager` in single-node, and `wazuh-master` and `wazuh-worker` in multi-node, instead of `manager`, `master` and `worker01`. The name is the value of `wazuh.cluster.node` in the events, so events from before and after the upgrade carry different values. To keep the old names, set `WAZUH_NODE_NAME` back to them in the Compose file you take:

  ```yaml
  environment:
    - WAZUH_NODE_NAME=worker01
  ```
