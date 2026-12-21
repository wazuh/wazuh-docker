# Docker Integration Tests

Workflow file: `.github/workflows/5_check_integration_tools.yml`

This workflow optionally builds Docker images from the PR branch, provisions a dedicated AWS VM, deploys the Wazuh Docker stack (single-node or multi-node), and runs the integration test suite against it via SSH.

A second, self-contained check lives in the repository and needs no AWS VM. Run it from the directory of a Compose file against a running deployment:

```bash
cd single-node
../tools/tests/check-default-credentials.sh
```

It asserts that the Wazuh indexer image ships none of the OpenSearch demo accounts and that no Wazuh indexer or Wazuh API account authenticates with its own username as its password. See [Credentials](../credentials.md).

---

## Triggers

| Mode | Trigger | Who can trigger |
|---|---|---|
| PR label | `pull_request` (`labeled`) on a non-draft PR opened from a branch of this repository | Anyone who can add labels (triage access or higher) |
| Manual | `workflow_dispatch` | Anyone with repo write access |

To run the tests on a pull request, add one of the labels listed in [pull_request (label) flow](#pull_request-label-flow). Each label added starts one run against the PR head at that moment:

- To run the tests again (for example after pushing new commits), remove the label and add it again.
- Labels added while the PR is a draft are ignored. Mark the PR as ready for review and add the label again.
- PRs opened from forks do not run: GitHub does not pass secrets or the OIDC token to `pull_request` runs from forks. Push the branch to this repository to test it.

---

## Execution Flows

### pull_request (label) flow

```mermaid
flowchart TD
    A[Label added to PR] --> B{Test label on a non-draft\nPR from this repository?}
    B -- No --> Z[Ignored]
    B -- Yes --> C[get_pr_info\nExtract PR data · Parse label]
    C --> D[prepare\nResolve branch · Read VERSION.json]
    D --> E[build_images\nBuild + push to ECR\nalways runs on PR label]
    E --> F{deployment_matrix}
    F --> G[docker_test\nsingle-node]
    F --> H[docker_test\nmulti-node]
```

**Labels:**

| Label | Deployment matrix |
|---|---|
| `test/docker` | `["single-node","multi-node"]` |
| `test/docker-single` | `["single-node"]` |
| `test/docker-multi` | `["multi-node"]` |

When triggered by a PR label, `build_images` **always** runs — images are always built from the PR branch and pushed to ECR.

### workflow_dispatch flow

```mermaid
flowchart TD
    A[Manual trigger] --> D[prepare\nResolve branch · Read VERSION.json]
    D --> E{Build needed?\nno version + no stage\n+ registry=ECR}
    E -- Yes --> F[build_images\nBuild + push to ECR]
    E -- No --> G{deployment_type input}
    F --> G
    G -- single-node --> H[docker_test\nsingle-node]
    G -- multi-node --> I[docker_test\nmulti-node]
    G -- both --> H & I
```

`build_images` is **skipped** when either `version` or `stage` is provided, or when `registry = DockerHub`.

---

## Parameters

### workflow_dispatch inputs

| Input | Required | Default | Description |
|---|---|---|---|
| `pr_head_ref` | Yes | — | Branch of `wazuh-docker` to test |
<<<<<<< HEAD
| `automation_reference` | No | `main` | Branch of `wazuh-automation` to use (`main` when the input is left empty) |
| `deployment_type` | Yes | — | `single-node`, `multi-node`, or `both` |
| `version` | No | — | Override image version (e.g. `5.1.0`). If empty, reads from `VERSION.json` |
=======
| `automation_reference` | No | `5.0.4` | Branch of `wazuh-automation` to use (`main` when the input is left empty) |
| `deployment_type` | Yes | — | `single-node`, `multi-node`, or `both` |
| `version` | No | — | Override image version (e.g. `5.0.4`). If empty, reads from `VERSION.json` |
>>>>>>> 046d6792b78de15f2827b35286a0879d09bd0260
| `stage` | No | — | Image stage suffix (e.g. `beta1`, `beta2-latest`). Required when `version` is set |
| `registry` | No | `ECR` | `ECR` (dev/built images) or `DockerHub` (released images) |

### pull_request (label) parameters

All parameters are derived automatically:

| Parameter | Source |
|---|---|
| `pr_head_ref` | PR head branch from the event payload |
| `deployment_matrix` | Mapped from the label name |
| `version` / `stage` | Read from `VERSION.json` on the PR branch |
| `registry` | Always ECR (images are always built) |
<<<<<<< HEAD
| `automation_reference` | Base branch of the PR (e.g. `main`) |
=======
| `automation_reference` | Base branch of the PR (e.g. `5.0.4`) |
>>>>>>> 046d6792b78de15f2827b35286a0879d09bd0260

---

## Image Resolution Scenarios

The workflow distinguishes five cases based on inputs:

| Case | `version` input | `stage` input | Registry | Action | Image tag |
|---|---|---|---|---|---|
| a.1 | empty | empty | ECR (or PR label) | **BUILD** from PR → ECR | `{version}-{stage}-latest` |
| a.2 | empty | empty | DockerHub | Pull (no build) | `{version}-{stage}` |
| b.1 | set | empty | ECR | Pull (no build) | `{version}-latest` |
| b.2 | set | empty | DockerHub | Pull (no build) | `{version}` |
| c | set or empty | set | ECR or DockerHub | Pull (no build) | `{version}-{stage}` |

> When neither `version` nor `stage` is set, `version` and `stage` are read from `VERSION.json` on the target branch.

> Case a.1 always applies when triggered by a PR label, regardless of the `registry` input (which is not available in that trigger mode).

---

## Job Details

### Job 1 — `get_pr_info` (pull_request only)

| Step | What it does |
|---|---|
| Extract PR data | Reads the PR number, head branch and head SHA from the event payload |
| Parse label | Maps the label name → `deployment_matrix` JSON |

### Job 2 — `prepare` (both triggers)

| Step | What it does |
|---|---|
| Resolve context | Reads inputs (workflow_dispatch) or `get_pr_info` outputs (pull_request) |
| Checkout `VERSION.json` | Sparse-checks out only `VERSION.json` from the target branch |
| Read version info | Extracts `version` and `stage` from `VERSION.json` |
| Show test plan | Logs the resolved image case (a.1/a.2/b.1/b.2/c) and writes a summary table |

Outputs: `pr_head_ref`, `deployment_matrix`, `wazuh_version`, `wazuh_stage`.

### Job 3 — `build_images` (conditional)

Calls the reusable workflow `.github/workflows/5_build_and_push_images.yml`.

**Runs when:** `version == ''` AND `stage == ''` AND (`registry == 'ECR'` OR `github.event_name == 'pull_request'`).

**Skipped when:** any explicit `version` or `stage` is provided, or `registry = DockerHub`.

| Parameter passed | Value |
|---|---|
| `image_tag` | `{wazuh_version}-{wazuh_stage}` |
| `docker_reference` | `pr_head_ref` |
| `wazuh_automation_reference` | `automation_reference` input |
| `products` | `wazuh-manager,wazuh-dashboard,wazuh-indexer,wazuh-agent` |
| `dev` | `true` |
| `id` | `docker-integration-{run_id}` |

### Job 4 — `docker_test` (matrix, both triggers)

Runs once per entry in `deployment_matrix`. Each instance provisions its own VM.

#### Setup

1. Checkout `wazuh-automation` at `automation_reference`
2. Checkout `wazuh-docker` at `pr_head_ref`
3. Resolve image configuration (see [Image Resolution Scenarios](#image-resolution-scenarios)) → sets `DOCKER_REGISTRY`, `DOCKER_TAG`, `DOCKER_VERSION`
4. Set up Python 3.12 and install `test_runner`
5. Configure AWS credentials via OIDC (`AWS_IAM_DOCKER_ROLE`)

#### Instance allocation

Provisions a dedicated AWS VM using the `deployability` allocator module:

```bash
wazuh-allocator \
  --action create \
  --provider aws \
  --size large \
  --composite-name ubuntu-24-amd64 \
  --instance-name gha_{run_id}_docker_{deployment_type} \
  --label-team devops \
  --label-termination-date 1d
```

The allocator writes `inventory.yml` with the SSH connection details (`ansible_host`, `ansible_port`, `ansible_user`, `ansible_ssh_private_key_file`). These are extracted and exported as `SSH_HOST`, `SSH_PORT`, `SSH_USER`, `SSH_KEY` environment variables.

#### VM configuration and Docker install

All subsequent steps run on the remote VM over SSH:

1. **Install Docker CE**: `curl -fsSL https://get.docker.com | sudo sh`
2. **Login to ECR** (when registry is ECR or trigger is a PR label): authenticates the VM's Docker daemon to the dev registry
3. **Set `vm.max_map_count=262144`**: required for OpenSearch/Wazuh Indexer

#### Certificate generation and config

Steps 1 to 3 run on the **runner**, and steps 4 and 5 on the VM:

1. **Download the tools** into `wazuh-docker/{deployment}/`:
   - `wazuh-certs-tool.sh`, from a presigned URL generated by `wazuh-automation/tools/sign_urls/generate_presigned_dev_urls.py --process build_docker`.

2. **Generate `config.yml`** inline based on deployment type:

   **single-node:**
   ```yaml
   nodes:
     indexer:  [{ name: wazuh.indexer,   dns: wazuh.indexer }]
     manager:  [{ name: wazuh.manager,   dns: wazuh.manager }]
     dashboard:[{ name: wazuh.dashboard, dns: wazuh.dashboard }]
   ```

   **multi-node:**
   ```yaml
   nodes:
     indexer:
       - { name: wazuh1.indexer, dns: wazuh1.indexer }
       - { name: wazuh2.indexer, dns: wazuh2.indexer }
       - { name: wazuh3.indexer, dns: wazuh3.indexer }
     manager:
       - { name: wazuh.master, dns: wazuh.master, node_type: master }
       - { name: wazuh.worker, dns: wazuh.worker, node_type: worker }
     dashboard: [{ name: wazuh.dashboard, dns: wazuh.dashboard }]
   ```

3. **Copy `wazuh-docker/` to VM** via SCP: `scp -r wazuh-docker {remote}:/tmp/wazuh-docker`

4. **Generate certificates on VM**: runs `tools/utils/deployment/certificates-conf.sh --cert --copy --priv --agent-san {SSH_HOST}` inside `/tmp/wazuh-docker/{deployment}/`

   `--agent-san` puts the VM's own address in the agent listener certificate of every manager node, which is the address an agent outside the Compose network dials on `1517`. In multi-node it is the only way to cover the shared `nginx` entry point, since the script rejects one address repeated across manager nodes in `config.yml`.

5. **Generate credentials on VM**: runs `tools/utils/deployment/credentials-conf.sh` in the same directory, with the library downloaded in step 1. It writes `config/credentials/{indexer,manager,dashboard}.env`, which the Compose files mount as secrets: without them, the containers do not start. The step then exports `WAZUH_INDEXER_ADMIN_PASSWORD` as `WAZUH_SERVICE_PASSWORD` and `WAZUH_MANAGER_API_PASSWORD` as `WAZUH_API_PASSWORD`, masked in the logs, for `test_runner` to authenticate against the indexer and the Server API.

#### Deployment

```bash
# On the VM
cd /tmp/wazuh-docker/{deployment_type}
sudo docker compose up -d
```

Waits up to **15 minutes** polling every 10 seconds until all non-nginx containers report `healthy` status.

After containers are healthy, waits for steady state:
- `single-node`: 60 seconds
- `multi-node`: 90 seconds

#### Agent listener certificate checks

Run on the VM once the containers are healthy, before the test module:

1. **Per manager node**: prints the ownership and mode of `/etc/wazuh-manager/certs`, and the subject, validity, SAN and extended key usage of `/etc/wazuh-manager/certs/remoted.pem`; verifies it against the mounted `/etc/wazuh-manager/certs/root-ca.pem`; and fails if two manager nodes present the same fingerprint. On the node that runs the Server API (the single-node manager, the multi-node master) it also verifies `etc/certs/apid.pem` against `etc/certs/root-ca.pem` and calls `https://<node>:55000/` with that CA, by name and without `-k`.
2. **From the host**: `sudo openssl s_client -connect localhost:1517 -CAfile config/root-ca/certs/root-ca.pem` has to report `Verify return code: 0 (ok)`, which is the check an agent outside the Compose network performs on the published port.

#### Test execution

```bash
test_runner \
  --test-type "docker-{deployment_type}" \
  --deployment-type "docker-{deployment_type}" \
  --ssh-host "{SSH_HOST}" \
  --ssh-port "{SSH_PORT}" \
  --ssh-key-path "{SSH_KEY}" \
  --ssh-username "{SSH_USER}" \
  --version "{DOCKER_VERSION}" \
  --log-level INFO \
  --output github \
  --output-file "test-results-docker-{deployment_type}.github"
```

| Argument | Value | Notes |
|---|---|---|
| `--test-type` | `docker-single-node` or `docker-multi-node` | Selects the test module set |
| `--deployment-type` | `docker-single-node` or `docker-multi-node` | Selects the deployment profile |
| `--ssh-host/port/key/username` | From allocator inventory | Connects to the allocated VM |
| `--version` | Resolved `DOCKER_VERSION` | Used for version assertion tests |
| `--output github` | — | Emits GitHub Actions annotations |

For details on what `docker-single-node` and `docker-multi-node` test types validate, see the `Integration Test Module — Description` of the internal documentation.

The step continues on error, so the results are reported and uploaded when a test fails. The last step of the job, `Fail the job when a test failed`, then fails the job.

#### Reporting

| Output | When | Content |
|---|---|---|
| Step summary | Always | Test results appended to `$GITHUB_STEP_SUMMARY` |
| PR comment | `pull_request` trigger only | Posts or updates a comment (marker: `<!-- docker-integration-check-{deployment} -->`) with ✅/❌ and results |
| Artifact: `test-results-docker-{deployment}-{run_id}` | Always | Results file, retained 7 days |
| Artifact: `docker-logs-{deployment}-{run_id}` | On failure only | Full `docker compose logs` output, retained 7 days |

#### Cleanup (always runs, even on failure)

1. `docker compose down -v` on the VM (stops containers and removes volumes)
2. Deallocate the VM:
   ```bash
   wazuh-allocator \
     --action delete \
     --track-output {ALLOCATOR_PATH}/track.yml
   ```

---

## Required Secrets and Variables

### Secrets

| Secret | Used by |
|---|---|
| `AWS_IAM_DOCKER_ROLE` | OIDC role for AWS operations (allocator + ECR) |
| `GH_CLONE_TOKEN` | Checkout `wazuh-automation` |
| `GITHUB_TOKEN` | PR comments (built-in) |

### Repository variables

| Variable | Used by |
|---|---|
| `IMAGE_REGISTRY_PROD` | DockerHub registry URL |
| `IMAGE_REGISTRY_DEV` | ECR registry URL |

---

## Permissions

| Permission | Purpose |
|---|---|
| `id-token: write` | OIDC authentication to AWS |
| `contents: read` | Checkout repository |
| `pull-requests: write` | Post PR comments |
| `issues: write` | Post comments via issues API |

---

## Instance Naming

Allocated VMs are named:

```
gha_{github.run_id}_docker_{deployment_type}
```

Example: `gha_12345678_docker_single-node`

VMs are tagged with `termination-date: 1d` — they are automatically terminated after 24 hours as a safety net, even if the cleanup step fails.
