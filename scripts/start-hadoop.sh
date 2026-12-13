#!/bin/bash
set -Eeuo pipefail

log() { echo "[INFO] $*"; }
fail() { echo "[ERROR] $*" >&2; exit 1; }

if [[ "$(id -u)" -ne 0 ]]; then
  fail "start-hadoop.sh must run as root to initialize SSH credentials and Hadoop services."
fi

# 0. Idempotently ensure the SSH account exists.
if ! id airflow-runner >/dev/null 2>&1; then
  useradd --create-home --shell /bin/bash airflow-runner
fi
install -d -o airflow-runner -g airflow-runner -m 0700 /home/airflow-runner/.ssh

# Install the public key mounted from the project. The source contains only a public key.
AUTHORIZED_KEYS_SOURCE="/opt/bootstrap/ssh/authorized_keys"
if [[ ! -s "$AUTHORIZED_KEYS_SOURCE" ]]; then
  fail "Missing SSH public key: $AUTHORIZED_KEYS_SOURCE. Restore config/ssh/authorized_keys before starting Hadoop."
fi
install -o airflow-runner -g airflow-runner -m 0600 \
  "$AUTHORIZED_KEYS_SOURCE" /home/airflow-runner/.ssh/authorized_keys

# Copy the Compose secret into the path used by Sqoop. Never print its contents.
SQOOP_SECRET_SOURCE="/run/secrets/sqoop_password"
if [[ ! -s "$SQOOP_SECRET_SOURCE" ]]; then
  fail "Missing Sqoop secret at $SQOOP_SECRET_SOURCE. Create secrets/sqoop_password.txt before starting Hadoop."
fi
install -o airflow-runner -g airflow-runner -m 0400 \
  "$SQOOP_SECRET_SOURCE" /home/airflow-runner/.sqoop-password

# Validate SSH daemon configuration and ensure its runtime directory exists.
mkdir -p /run/sshd
if [[ -x /usr/sbin/sshd ]]; then
  /usr/sbin/sshd -t
  if ! pgrep -x sshd >/dev/null 2>&1; then
    /usr/sbin/sshd
  fi
else
  fail "OpenSSH server binary /usr/sbin/sshd was not found in the base image."
fi

log "SSH account, authorized_keys and Sqoop password file are ready."

# 1. Check NameNode storage without overwriting existing metadata.
NAMENODE_DIR="/data/hdfs/namenode"
VERSION_FILE="${NAMENODE_DIR}/current/VERSION"
mkdir -p "$NAMENODE_DIR"

if [[ -s "$VERSION_FILE" ]]; then
  log "NameNode is already initialized; preserving existing HDFS metadata."
else
  shopt -s dotglob nullglob
  entries=("$NAMENODE_DIR"/*)
  if (( ${#entries[@]} > 0 )); then
    fail "NameNode directory contains data but current/VERSION is missing; refusing to format."
  fi
  log "New NameNode volume detected; formatting NameNode for the first time."
  hdfs namenode -format -nonInteractive
  [[ -s "$VERSION_FILE" ]] || fail "NameNode formatting failed."
fi

# 2. Start HDFS daemons.
log "Starting NameNode..."
hdfs --daemon start namenode
log "Starting DataNode..."
hdfs --daemon start datanode

# 3. Start YARN daemons.
log "Starting ResourceManager..."
yarn --daemon start resourcemanager
log "Starting NodeManager..."
yarn --daemon start nodemanager

log "Hadoop services started. Container will remain running."
exec tail -f /dev/null
