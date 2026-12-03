#!/bin/bash
# Wazuh Docker Copyright (C) Wazuh Inc. (License GPLv2)
#
# Loads the security configuration files of this container into the security
# index of the running cluster.
#
# WARNING: with no arguments this replaces the whole security configuration of
# the cluster with the one in the image. Internal users that are not in the
# image are deleted, custom role mappings are reverted and every password is
# replaced by what this container's internal_users.yml holds: the digests of
# its first start, or, in a recreated container, placeholders that no password
# matches. To change a password without any of that, use
# password-tool.sh, which patches the configuration the cluster is running.
# See docs/ref/credentials.md.
#
# Overridable: CACERT, CERT, KEY, HOST, PORT, FILE, TYPE, BACKUP, WAIT_SECONDS.

set -o pipefail

OPENSEARCH_HOME=${OPENSEARCH_HOME:-/usr/share/wazuh-indexer}
OPENSEARCH_PATH_CONF=${OPENSEARCH_PATH_CONF:-${OPENSEARCH_HOME}/config}

CACERT=${CACERT:-${OPENSEARCH_PATH_CONF}/certs/root-ca.pem}
CERT=${CERT:-${OPENSEARCH_PATH_CONF}/certs/admin.pem}
KEY=${KEY:-${OPENSEARCH_PATH_CONF}/certs/admin-key.pem}
HOST=${HOST:-localhost}
PORT=${PORT:-9200}
# The security plugin and its configuration directory are named
# wazuh-indexer-security in packages built from the Wazuh fork,
# opensearch-security before.
SECURITY_PLUGIN_DIR=${OPENSEARCH_HOME}/plugins/wazuh-indexer-security
[ -d "${SECURITY_PLUGIN_DIR}" ] || SECURITY_PLUGIN_DIR=${OPENSEARCH_HOME}/plugins/opensearch-security
if [ -z "${SECURITY_CONFIG_DIR}" ]; then
    SECURITY_CONFIG_DIR=${OPENSEARCH_PATH_CONF}/wazuh-indexer-security
    [ -d "${SECURITY_CONFIG_DIR}" ] || SECURITY_CONFIG_DIR=${OPENSEARCH_PATH_CONF}/opensearch-security
fi
WAIT_SECONDS=${WAIT_SECONDS:-120}

for file in "${CACERT}" "${CERT}" "${KEY}"; do
    if [ ! -r "${file}" ]; then
        echo "securityadmin.sh: cannot read ${file}." >&2
        echo "securityadmin.sh: set CACERT, CERT and KEY to the admin certificate of this deployment." >&2
        exit 1
    fi
done

waited=0
until curl -sk --max-time 5 "https://${HOST}:${PORT}/" >/dev/null 2>&1; do
    if [ "${waited}" -ge "${WAIT_SECONDS}" ]; then
        echo "securityadmin.sh: ${HOST}:${PORT} did not answer after ${WAIT_SECONDS}s." >&2
        exit 1
    fi
    sleep 5
    waited=$((waited + 5))
done

args=()
if [ -n "${BACKUP}" ]; then
    args+=(-backup "${BACKUP}")
elif [ -n "${FILE}" ]; then
    args+=(-f "${FILE}")
else
    args+=(-cd "${SECURITY_CONFIG_DIR}")
fi
[ -n "${TYPE}" ] && args+=(-t "${TYPE}")

OPENSEARCH_JAVA_HOME=${OPENSEARCH_JAVA_HOME:-${OPENSEARCH_HOME}/jdk} \
OPENSEARCH_PATH_CONF=${OPENSEARCH_PATH_CONF} \
bash "${SECURITY_PLUGIN_DIR}/tools/securityadmin.sh" \
    "${args[@]}" \
    -icl -nhnv \
    -h "${HOST}" -p "${PORT}" \
    -cacert "${CACERT}" -cert "${CERT}" -key "${KEY}" \
    "$@"
