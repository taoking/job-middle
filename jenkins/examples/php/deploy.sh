#!/usr/bin/env bash
set -euo pipefail

: "${APP_NAME:?APP_NAME is required}"
: "${DEPLOY_HOST:?DEPLOY_HOST is required}"
: "${DEPLOY_USER:?DEPLOY_USER is required}"
: "${DEPLOY_ROOT:?DEPLOY_ROOT is required}"
: "${PHP_FPM_SERVICE:?PHP_FPM_SERVICE is required}"
: "${NGINX_SERVICE:?NGINX_SERVICE is required}"
: "${RELEASE_ID:?RELEASE_ID is required}"
: "${TAR_FILE:?TAR_FILE is required}"

REMOTE_RELEASE_DIR="${DEPLOY_ROOT}/releases/${RELEASE_ID}"
REMOTE_CURRENT="${DEPLOY_ROOT}/current"
REMOTE_SHARED="${DEPLOY_ROOT}/shared"

scp "${TAR_FILE}" "${DEPLOY_USER}@${DEPLOY_HOST}:/tmp/${APP_NAME}-${RELEASE_ID}.tgz"

ssh "${DEPLOY_USER}@${DEPLOY_HOST}" bash <<EOF
set -euo pipefail
mkdir -p "${REMOTE_RELEASE_DIR}"
mkdir -p "${REMOTE_SHARED}/storage"
tar -xzf "/tmp/${APP_NAME}-${RELEASE_ID}.tgz" -C "${REMOTE_RELEASE_DIR}"
rm -f "/tmp/${APP_NAME}-${RELEASE_ID}.tgz"

if [ -f "${REMOTE_SHARED}/.env" ]; then
  ln -sfn "${REMOTE_SHARED}/.env" "${REMOTE_RELEASE_DIR}/.env"
fi

if [ -d "${REMOTE_RELEASE_DIR}/storage" ]; then
  rm -rf "${REMOTE_RELEASE_DIR}/storage"
fi
ln -sfn "${REMOTE_SHARED}/storage" "${REMOTE_RELEASE_DIR}/storage"

ln -sfn "${REMOTE_RELEASE_DIR}" "${REMOTE_CURRENT}"

sudo systemctl reload "${PHP_FPM_SERVICE}"
sudo systemctl reload "${NGINX_SERVICE}"
EOF
