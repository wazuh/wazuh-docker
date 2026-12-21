# Reference Manual - Configuration

<<<<<<< HEAD
This section details how to configure your Wazuh-Docker deployment (version 5.1.0). Proper configuration is key to tailoring the Wazuh stack to your specific needs, managing data persistence, and integrating with your environment.
=======
This section details how to configure your Wazuh-Docker deployment (version 5.0.4). Proper configuration is key to tailoring the Wazuh stack to your specific needs, managing data persistence, and integrating with your environment.
>>>>>>> 046d6792b78de15f2827b35286a0879d09bd0260

## Overview of Configuration Methods

Configuring Wazuh components within a Docker environment typically involves several methods:

1.  **[Environment Variables](environment-variables.md)**:
    * Many container settings are controlled by passing environment variables at runtime (e.g., via the `docker-compose.yml` file or `docker run` commands).
    * These are used for cluster names, node settings and other operational parameters. Passwords are not set here: each deployment generates its own, see [Credentials](../credentials.md).

2.  **[Configuration Files](configuration-files.md)**:
    * Core Wazuh components (manager, indexer, dashboard) rely on their traditional configuration files (e.g., `wazuh-manager.conf`, `opensearch.yml`, `opensearch_dashboards.yml`).
    * To customize these, you typically mount your custom configuration files into the containers, replacing or supplementing the defaults. This is managed using Docker volumes in your `docker-compose.yml`.

3.  **Docker Compose File (`docker-compose.yml`)**:
    * The `docker-compose.yml` file itself is a primary configuration tool. It defines:
        * Which services (containers) to run.
        * The Docker images to use.
        * Port mappings.
        * Volume mounts for persistent data and custom configurations.
        * Network configurations.
        * Resource limits (CPU, memory).
        * Dependencies between services.

4.  **Persistent Data Volumes**:
    * Configuration related to data storage (e.g., paths for Wazuh Indexer data, Wazuh manager logs and agent keys) is managed through Docker volumes. Persisting these volumes ensures your data and critical configurations survive container restarts or recreations.
