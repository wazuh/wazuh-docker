#!/bin/bash

# Path configuration (adjust according to your folder structure)
CERT_TOOL="./wazuh-certs-tool.sh"
CONFIG_FILE="./config.yml"
OUTPUT_DIR="./wazuh-certificates" # Folder created by the script by default

# Parse arguments
DO_CERT=false
DO_COPY=false
DO_PRIV=false
AGENT_SAN=()
API_SAN=()

usage() {
  echo "Usage: $0 [--cert] [--copy] [--priv] [--agent-san <ip|dns>]... [--api-san <ip|dns>]..."
  echo "  --cert       Generate certificates using wazuh-certs-tool.sh"
  echo "  --copy       Copy certificates to the corresponding config directories"
  echo "  --priv       Set ownership and permissions on the certificate files"
  echo "  --agent-san  Additional address for the manager agent listener"
  echo "               certificates. Repeat it for more than one."
  echo "  --api-san    Additional address for the manager Server API"
  echo "               certificates. Repeat it for more than one."
}

while [ $# -gt 0 ]; do
  case $1 in
    --cert) DO_CERT=true; shift ;;
    --copy) DO_COPY=true; shift ;;
    --priv) DO_PRIV=true; shift ;;
    --agent-san)
      if [ -z "$2" ]; then
        echo "Missing <ip|dns> after --agent-san"
        usage
        exit 1
      fi
      AGENT_SAN+=(--agent-san "$2")
      shift 2
      ;;
    --api-san)
      if [ -z "$2" ]; then
        echo "Missing <ip|dns> after --api-san"
        usage
        exit 1
      fi
      API_SAN+=(--api-san "$2")
      shift 2
      ;;
    *)
      echo "Unknown option: $1"
      usage
      exit 1
      ;;
  esac
done

if ! $DO_CERT && ! $DO_COPY && ! $DO_PRIV; then
  usage
  exit 1
fi

# ---------------------------------------------------------------------------
# Parse config.yml to extract node names per section (indexer, manager, dashboard)
# ---------------------------------------------------------------------------
parse_config() {
  local section=""
  INDEXER_NODES=()
  MANAGER_NODES=()
  DASHBOARD_NODES=()

  while IFS= read -r line; do
    # Detect section headers (e.g., "  indexer:", "  manager:", "  dashboard:")
    if echo "$line" | grep -qE '^\s+indexer:\s*$'; then
      section="indexer"
      continue
    elif echo "$line" | grep -qE '^\s+manager:\s*$'; then
      section="manager"
      continue
    elif echo "$line" | grep -qE '^\s+dashboard:\s*$'; then
      section="dashboard"
      continue
    fi

    # Extract node name from "- name: <value>" lines
    if echo "$line" | grep -qE '^\s+-\s+name:'; then
      local name
      name=$(echo "$line" | sed 's/.*name:\s*//' | tr -d ' "'\''')
      case $section in
        indexer)   INDEXER_NODES+=("$name") ;;
        manager)   MANAGER_NODES+=("$name") ;;
        dashboard) DASHBOARD_NODES+=("$name") ;;
      esac
    fi
  done < "$CONFIG_FILE"
}

# Convert node name to directory name (replace . with _)
node_to_dir() {
  echo "$1" | tr '.' '_'
}

# ---------------------------------------------------------------------------
# Main logic
# ---------------------------------------------------------------------------

# Parse config.yml
export WAZUH_UID=101
export WAZUH_GID=101
export CERT_UID="${SUDO_UID:-$(id -u)}"
export CERT_GID="${SUDO_GID:-$(id -g)}"
if $DO_COPY || $DO_PRIV; then
  if [ ! -f "$CONFIG_FILE" ]; then
    echo "Error: Configuration file $CONFIG_FILE not found."
    exit 1
  fi
  parse_config
  echo "Detected indexer nodes:   ${INDEXER_NODES[*]}"
  echo "Detected manager nodes:   ${MANAGER_NODES[*]}"
  echo "Detected dashboard nodes: ${DASHBOARD_NODES[*]}"
fi

# 1. Generate certificates
if $DO_CERT; then
  echo "Generating certificates"
  rc=0
  bash "$CERT_TOOL" -A "${AGENT_SAN[@]}" "${API_SAN[@]}" || rc=$?
  # wazuh-certs-tool.sh rewrites config.yml as root with mode 0600
  if [ "$(id -u)" -eq 0 ]; then
    chown "${CERT_UID}:${CERT_GID}" "$CONFIG_FILE"
  fi
  if [ "$rc" -ne 0 ]; then
    echo "Error: wazuh-certs-tool.sh failed (exit code $rc). No certificates were copied." >&2
    exit 1
  fi
fi

# 2. Copy certificates to config directories
if $DO_COPY; then
  if [ ! -d "$OUTPUT_DIR" ]; then
    echo "Error: $OUTPUT_DIR not found. Run with --cert first." >&2
    exit 1
  fi
  FIRST_INDEXER=true
  for node in "${INDEXER_NODES[@]}"; do
    dir_name=$(node_to_dir "$node")
    echo "Copying certificates for indexer: $node -> config/$dir_name/certs/"
    mkdir -p "./config/$dir_name/certs"
    cp "$OUTPUT_DIR/${node}"{.pem,-key.pem} "./config/$dir_name/certs/"
    if $FIRST_INDEXER; then
      cp "$OUTPUT_DIR"/admin* "./config/$dir_name/certs/"
      FIRST_INDEXER=false
    fi
  done

  for node in "${MANAGER_NODES[@]}"; do
    dir_name=$(node_to_dir "$node")
    if [ ! -f "$OUTPUT_DIR/${node}-remoted.pem" ] || [ ! -f "$OUTPUT_DIR/${node}-remoted-key.pem" ]; then
      echo "Error: $OUTPUT_DIR/${node}-remoted.pem or ${node}-remoted-key.pem is missing."
      echo "The Wazuh manager does not start without the agent listener certificate."
      exit 1
    fi
    if [ ! -f "$OUTPUT_DIR/${node}-apid.pem" ] || [ ! -f "$OUTPUT_DIR/${node}-apid-key.pem" ]; then
      echo "Error: $OUTPUT_DIR/${node}-apid.pem or ${node}-apid-key.pem is missing."
      echo "The Wazuh manager does not start without the Server API certificate."
      echo "Use a wazuh-certs-tool.sh that issues it."
      exit 1
    fi
    echo "Copying certificates for manager: $node -> config/$dir_name/certs/"
    mkdir -p "./config/$dir_name/certs"
    cp "$OUTPUT_DIR/${node}"{-remoted.pem,-remoted-key.pem,-apid.pem,-apid-key.pem} "./config/$dir_name/certs/"
  done

  for node in "${DASHBOARD_NODES[@]}"; do
    dir_name=$(node_to_dir "$node")
    echo "Copying certificates for dashboard: $node -> config/$dir_name/certs/"
    mkdir -p "./config/$dir_name/certs"
    cp "$OUTPUT_DIR/${node}"{.pem,-key.pem} "./config/$dir_name/certs/"
  done
  echo "Copying root-ca certificates -> config/root-ca/certs/"
  mkdir -p "./config/root-ca/certs"
  cp "$OUTPUT_DIR"/root-ca* "./config/root-ca/certs/"
fi

# 3. Set ownership and permissions
# The files are 0:101 so the service account of the images reads them. The
# directories that hold them are root's alone: a container opens each file
# through its own bind mount, which does not cross them, while on the host they
# keep out whatever local group has gid 101.
lock_certs_dir() {
  chown 0:0 "$1"
  chmod 700 "$1"
}

if $DO_PRIV; then
  for node in "${INDEXER_NODES[@]}"; do
    dir_name=$(node_to_dir "$node")
    # The indexer resolver uses a mounted pair only when root owns it; the
    # indexer reads it through its group. The admin pair is root's alone:
    # securityadmin runs as root.
    echo "Setting permissions for indexer $node (0:${WAZUH_GID}, admin 0:0)"
    chown -R 0:${WAZUH_GID} "./config/$dir_name/certs"
    chmod 640 "./config/$dir_name/certs/"*
    for admin_file in "./config/$dir_name/certs/admin.pem" "./config/$dir_name/certs/admin-key.pem"; do
      if [ -f "$admin_file" ]; then
        chown 0:0 "$admin_file"
        chmod 600 "$admin_file"
      fi
    done
    lock_certs_dir "./config/$dir_name/certs"
  done

  for node in "${MANAGER_NODES[@]}"; do
    dir_name=$(node_to_dir "$node")
    echo "Setting permissions for manager $node (0:${WAZUH_GID})"
    chown -R 0:${WAZUH_GID} "./config/$dir_name/certs"
    chmod 640 "./config/$dir_name/certs/"*
    lock_certs_dir "./config/$dir_name/certs"
  done

  for node in "${DASHBOARD_NODES[@]}"; do
    dir_name=$(node_to_dir "$node")
    echo "Setting permissions for dashboard $node (0:${WAZUH_GID})"
    chown -R 0:${WAZUH_GID} "./config/$dir_name/certs"
    chmod 640 "./config/$dir_name/certs/"*
    lock_certs_dir "./config/$dir_name/certs"
  done
  echo "Setting permissions for root-ca certificates (0:${WAZUH_GID})"
  chown -R 0:${WAZUH_GID} "./config/root-ca/certs"
  chmod 640 "./config/root-ca/certs/"*
  lock_certs_dir "./config/root-ca/certs"
fi

echo "Process completed."
