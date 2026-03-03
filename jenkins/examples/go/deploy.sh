#!/usr/bin/env bash
set -euo pipefail

: "${APP_NAME:?APP_NAME is required}"
: "${DEPLOY_HOST:?DEPLOY_HOST is required}"
: "${DEPLOY_USER:?DEPLOY_USER is required}"
: "${DEPLOY_ROOT:?DEPLOY_ROOT is required}"
: "${SERVICE_NAME:?SERVICE_NAME is required}"
: "${RELEASE_ID:?RELEASE_ID is required}"
: "${BIN_FILE:?BIN_FILE is required}"
: "${HEALTHCHECK_URL:?HEALTHCHECK_URL is required}"

REMOTE_RELEASE_DIR="${DEPLOY_ROOT}/releases/${RELEASE_ID}"
REMOTE_CURRENT="${DEPLOY_ROOT}/current"

ssh "${DEPLOY_USER}@${DEPLOY_HOST}" "mkdir -p '${REMOTE_RELEASE_DIR}'"
scp "${BIN_FILE}" "${DEPLOY_USER}@${DEPLOY_HOST}:${REMOTE_RELEASE_DIR}/${APP_NAME}"

ssh "${DEPLOY_USER}@${DEPLOY_HOST}" bash <<EOF
set -euo pipefail
chmod +x "${REMOTE_RELEASE_DIR}/${APP_NAME}"
ln -sfn "${REMOTE_RELEASE_DIR}" "${REMOTE_CURRENT}"
sudo systemctl restart "${SERVICE_NAME}"
EOF

ssh "${DEPLOY_USER}@${DEPLOY_HOST}" "curl -fsS '${HEALTHCHECK_URL}'"
