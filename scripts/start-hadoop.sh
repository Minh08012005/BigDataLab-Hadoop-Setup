
#!/bin/bash

set -Eeuo pipefail

echo "========================================"
echo "       Starting Hadoop Services"
echo "========================================"

# ========================================
# 1. Check NameNode storage
# ========================================

NAMENODE_DIR="/data/hdfs/namenode"
VERSION_FILE="${NAMENODE_DIR}/current/VERSION"

mkdir -p "$NAMENODE_DIR"

if [[ -s "$VERSION_FILE" ]]; then

    echo "[INFO] NameNode is already initialized."
    echo "[INFO] Skipping format."
    echo "[INFO] Existing HDFS metadata will be preserved."

else

    # Check whether the directory contains existing data
    shopt -s dotglob nullglob
    entries=("$NAMENODE_DIR"/*)

    if (( ${#entries[@]} > 0 )); then
        echo "[ERROR] NameNode directory contains data,"
        echo "        but current/VERSION is missing."
        echo "[ERROR] Refusing to format."
        echo "[ERROR] Please investigate the existing data."
        exit 1
    fi

    echo "[INFO] New NameNode volume detected."
    echo "[INFO] Formatting NameNode for the first time..."

    hdfs namenode -format -nonInteractive

    if [[ ! -s "$VERSION_FILE" ]]; then
        echo "[ERROR] NameNode formatting failed."
        exit 1
    fi

    echo "[INFO] NameNode formatted successfully."

fi

# ========================================
# 2. Start HDFS
# ========================================

echo "[INFO] Starting NameNode..."
hdfs --daemon start namenode

echo "[INFO] Starting DataNode..."
hdfs --daemon start datanode

# ========================================
# 3. Start YARN
# ========================================

echo "[INFO] Starting ResourceManager..."
yarn --daemon start resourcemanager

echo "[INFO] Starting NodeManager..."
yarn --daemon start nodemanager

# ========================================
# 4. Finish
# ========================================

echo "========================================"
echo "       Hadoop services started!"
echo "========================================"

# Keep container running
exec tail -f /dev/null
