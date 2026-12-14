#!/bin/bash
# Wazuh App Copyright (C) Wazuh Inc. (License GPLv2)
#
# Changes the passwords of the Wazuh API users of this manager node, and prints
# the new ones with the commands that apply them to the dashboard and to
# config/credentials/*.env. It stores nothing itself.
# See docs/ref/credentials.md.

set -o pipefail

USERS=(wazuh wazuh-internal-client)

# Where each account is recorded (config/credentials/<file>.env) and which
# component stores it.
declare -A ENV_KEY=([wazuh]="WAZUH_MANAGER_API_PASSWORD" [wazuh-internal-client]="WAZUH_MANAGER_WUI_PASSWORD")
declare -A ENV_FILES=([wazuh]="manager" [wazuh-internal-client]="manager dashboard")
declare -A CONSUMERS=([wazuh-internal-client]="dashboard:wazuh_core.hosts.default.password")

RBAC_DB="/var/wazuh-manager/api/configuration/security/rbac.db"

error() {
  echo "password-tool.sh: $*" >&2
}

# Password generation and policy: the rule the package resolvers apply. The
# manager package ships its resolver in Python, with no shell library to load.
PASSWORD_POLICY="/password-policy.sh"
if ! . "${PASSWORD_POLICY}" 2>/dev/null || ! declare -F common_passwordGenerate >/dev/null; then
  error "cannot load ${PASSWORD_POLICY}"
  exit 1
fi

usage() {
  cat <<USAGE
Usage: password-tool.sh <action>

  -a, --all              Change the password of every account.
  -u, --user <account>   Change the password of one account.
  --stdin                Read the new password from standard input instead of
                         generating one. Only with --user.
  -h, --help             Show this help.

Accounts: ${USERS[*]}
USAGE
}

# The rule the package resolvers apply (password-policy.sh), so a rotated
# password is one every component would also accept at start.
generate_password() {
  common_passwordGenerate
}

validate_password() {
  local reason
  if ! reason=$(common_passwordValidate "$1" 2>&1); then
    error "${reason}"
    return 1
  fi
}

# How a rotated password reaches the rest of the deployment. The other
# components keep the value they stored at their first start (their keystore
# wins over the environment), so recreating them is not enough: each one that
# consumes the account gets the new value in its keystore and is restarted.
# config/credentials/*.env is the operator's record, updated so a deployment
# started from scratch uses the same passwords.
print_follow_up() {
  local user key files consumer
  echo "Apply the new passwords to the rest of the deployment, from the directory of"
  echo "its docker-compose.yml."
  echo "Each block first asks for the account's new password, the one shown above,"
  echo "so the password does not end up in the shell history or the process list."
  echo "Paste each block whole, from { to }: the shell reads all of it before it"
  echo "asks for the password."
  echo
  for user in "${selected[@]}"; do
    key=${ENV_KEY[${user}]}
    echo "  ${user}:"
    printf "    { printf 'New %s password: '; stty -echo; IFS= read -r WAZUH_NEW_PASSWORD; stty echo; echo\n" "${user}"
    for files in ${ENV_FILES[${user}]}; do
      printf "    sed -i -e '/^%s=/d' -e '\$a\\\\' config/credentials/%s.env && printf '%s=%%s\\\\n' \"\$WAZUH_NEW_PASSWORD\" >> config/credentials/%s.env\n" "${key}" "${files}" "${key}" "${files}"
    done
    for consumer in ${CONSUMERS[${user}]}; do
      case "${consumer}" in
        dashboard:*)
          printf "    printf '%%s' \"\$WAZUH_NEW_PASSWORD\" | docker compose exec -T -e OSD_PATH_CONF=/usr/share/wazuh-dashboard/config wazuh.dashboard /usr/share/wazuh-dashboard/bin/opensearch-dashboards-keystore add --allow-root -f --stdin %s\n" "${consumer#dashboard:}"
          echo "    docker compose restart wazuh.dashboard"
          ;;
      esac
    done
    echo "    unset WAZUH_NEW_PASSWORD; }"
    echo
  done
}

target=""
from_stdin=0

while [ -n "$1" ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    -a|--all) target="all"; shift ;;
    -u|--user) target="$2"; shift 2 ;;
    --stdin) from_stdin=1; shift ;;
    *) usage >&2; exit 2 ;;
  esac
done

[ -n "${target}" ] || { usage >&2; exit 2; }

selected=()
if [ "${target}" = "all" ]; then
  selected=("${USERS[@]}")
else
  for user in "${USERS[@]}"; do
    [ "${user}" = "${target}" ] && selected=("${user}")
  done
  if [ "${#selected[@]}" -eq 0 ]; then
    error "unknown account '${target}'. Accounts: ${USERS[*]}"
    exit 2
  fi
fi

# Before the first start there is no user database: 1-credentials creates it
# from config/credentials/manager.env. Opening it here would create one with the
# defaults, which the first start would then take as already seeded.
# A worker never has one: the Wazuh API runs on the master.
if [ ! -s "${RBAC_DB}" ] && \
   [ "$(/var/wazuh-manager/bin/wazuh-manager-conf get cluster.node_type 2>/dev/null)" = "worker" ]; then
  error "this node is a cluster worker and has no Wazuh API user database;"
  error "change the passwords on the master node"
  exit 1
fi
if [ ! -s "${RBAC_DB}" ]; then
  error "the Wazuh API user database does not exist yet; the first start of the"
  error "manager creates it with the passwords in config/credentials/manager.env"
  exit 1
fi

declare -A NEW_PASSWORD=()

if [ "${from_stdin}" -eq 1 ]; then
  if [ "${target}" = "all" ]; then
    error "--stdin changes one account; it would give every account the same password"
    exit 2
  fi

  IFS= read -r password
  if ! validate_password "${password}"; then
    exit 2
  fi
  NEW_PASSWORD["${selected[0]}"]="${password}"
else
  for user in "${selected[@]}"; do
    if ! NEW_PASSWORD["${user}"]=$(generate_password); then
      error "could not generate a password for '${user}'"
      exit 1
    fi
  done
fi

credentials=""
for user in "${selected[@]}"; do
  credentials="${credentials}${user}=${NEW_PASSWORD[${user}]}"$'\n'
done

updated=$(cd /var/wazuh-manager && \
          WAZUH_API_CREDENTIALS="${credentials}" \
          /var/wazuh-manager/framework/python/bin/python3 /etc/wazuh-api-users.py)
update_status=$?

# Each account is committed on its own, so a failure can leave some of them
# changed. Those are shown all the same: their new password is already in use.
changed=()
for user in "${selected[@]}"; do
  grep -qxF "${user}" <<< "${updated}" && changed+=("${user}")
done
if [ "${#changed[@]}" -eq 0 ]; then
  exit 1
fi
selected=("${changed[@]}")

echo
echo "Changed on this manager node:"
echo
for user in "${selected[@]}"; do
  printf '  %-22s %s\n' "${user}" "${NEW_PASSWORD[${user}]}"
done
echo
echo "This is the only time these passwords are shown. Nothing is stored."
echo

print_follow_up

echo "On a cluster, only the master has a Wazuh API user database. A worker that is"
echo "promoted to master creates its own from config/credentials/manager.env when its"
echo "container is recreated, so keep that file updated with the commands above."

if [ "${update_status}" -ne 0 ]; then
  echo
  error "only the accounts listed above were changed; the others keep their password"
  exit 1
fi
