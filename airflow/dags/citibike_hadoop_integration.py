from datetime import datetime

from airflow import DAG
from airflow.providers.ssh.operators.ssh import SSHOperator


with DAG(
    dag_id="citibike_hadoop_integration",
    description="Airflow integration with Hadoop, Sqoop and Hive",
    start_date=datetime(2024, 1, 1),
    schedule=None,
    catchup=False,
    tags=["nhom6", "hadoop", "integration"],
) as dag:

    check_ssh = SSHOperator(
        task_id="check_ssh_connection",
        ssh_conn_id="hadoop_ssh",
        command="whoami && hostname",
        cmd_timeout=30,
    )

    check_hdfs = SSHOperator(
        task_id="check_hdfs",
        ssh_conn_id="hadoop_ssh",
        command=r"""
set -e
export JAVA_HOME=/opt/java/openjdk
export HADOOP_HOME=/opt/hadoop
export PATH="$JAVA_HOME/bin:$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$PATH"

echo "Checking Hadoop environment..."
java -version
hdfs dfs -ls /
""",
        cmd_timeout=60,
    )

    sqoop_import = SSHOperator(
        task_id="sqoop_import",
        ssh_conn_id="hadoop_ssh",
        command=r"""
set -Eeuo pipefail

export JAVA_HOME=/opt/java/openjdk
export HADOOP_HOME=/opt/hadoop
export SQOOP_HOME=/opt/sqoop
export PATH="$JAVA_HOME/bin:$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$SQOOP_HOME/bin:$PATH"

PASSWORD_FILE="/home/airflow-runner/.sqoop-password"
JDBC_DRIVER_JAR="/opt/sqoop/lib/postgresql-42.2.27.jar"

if [[ ! -r "$PASSWORD_FILE" || ! -s "$PASSWORD_FILE" ]]; then
  echo "ERROR: Sqoop password file is missing, empty, or unreadable: $PASSWORD_FILE" >&2
  exit 2
fi
if [[ ! -r "$JDBC_DRIVER_JAR" ]]; then
  echo "ERROR: PostgreSQL JDBC driver is missing: $JDBC_DRIVER_JAR" >&2
  exit 3
fi

RUN_ID="{{ ts_nodash }}"
DEST="/raw/citibike/sqoop/airflow_${RUN_ID}"
echo "Sqoop destination: $DEST"

hdfs dfs -mkdir -p /raw/citibike/sqoop
hdfs dfs -rm -r -f "$DEST"

sqoop import \
  --connect jdbc:postgresql://citibike-postgres:5432/citibike \
  --username student \
  --password-file "file://${PASSWORD_FILE}" \
  --driver org.postgresql.Driver \
  --table citibike_trips_lab \
  --target-dir "$DEST" \
  --num-mappers 1 \
  --as-textfile \
  --fields-terminated-by '\t'

hdfs dfs -test -e "$DEST/_SUCCESS"
hdfs dfs -ls -h "$DEST"
echo "Imported record count:"
hdfs dfs -cat "$DEST/part-m-*" | wc -l
echo "SQOOP_IMPORT_SUCCESS"
""",
        cmd_timeout=1800,
    )

    hive_clean = SSHOperator(
        task_id="hive_clean",
        ssh_conn_id="hadoop_ssh",
        command=r"""
set -Eeuo pipefail

export JAVA_HOME=/opt/java/openjdk
export HADOOP_HOME=/opt/hadoop
export HIVE_HOME=/opt/hive
export PATH="$JAVA_HOME/bin:$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$HIVE_HOME/bin:$PATH"

RUN_ID="{{ ts_nodash }}"
DEST="/raw/citibike/sqoop/airflow_${RUN_ID}"
echo "Hive input: $DEST"

hdfs dfs -test -e "$DEST/_SUCCESS"
hive --hivevar INPUT_HDFS_PATH="$DEST" -f /opt/hive/scripts/citibike_clean.hql
hdfs dfs -ls -h /processed/citibike/hive_cleaned

echo "HIVE_CLEAN_SUCCESS"
""",
        cmd_timeout=1800,
    )
    
    pig_clean = SSHOperator(
        task_id="pig_clean",
        ssh_conn_id="hadoop_ssh",
        command=r"""
set -Eeuo pipefail

export JAVA_HOME=/opt/java/openjdk
export HADOOP_HOME=/opt/hadoop
export PIG_HOME=/opt/pig
export PATH="$JAVA_HOME/bin:$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$PIG_HOME/bin:$PATH"

RUN_ID="{{ ts_nodash }}"

INPUT_HDFS_PATH="/raw/citibike/sqoop/airflow_${RUN_ID}"
OUTPUT_HDFS_PATH="/processed/citibike/pig_cleaned/airflow_${RUN_ID}"

PIG_SCRIPT="/opt/pig/scripts/citibike_clean.pig"

echo "Pig input: $INPUT_HDFS_PATH"
echo "Pig output: $OUTPUT_HDFS_PATH"

# Verify input data
hdfs dfs -test -e "$INPUT_HDFS_PATH/_SUCCESS"

# Verify Pig script
test -r "$PIG_SCRIPT"

# Prepare output directory for this DAG run
hdfs dfs -rm -r -f "$OUTPUT_HDFS_PATH"

# Execute Pig cleaning
pig -x mapreduce \
    -param INPUT_HDFS_PATH="$INPUT_HDFS_PATH" \
    -param OUTPUT_HDFS_PATH="$OUTPUT_HDFS_PATH" \
    "$PIG_SCRIPT"

# Verify output
hdfs dfs -ls -h "$OUTPUT_HDFS_PATH"

echo "Pig cleaned record count:"
hdfs dfs -cat "$OUTPUT_HDFS_PATH/part-m-*" | wc -l

echo "PIG_CLEAN_SUCCESS"
""",
        cmd_timeout=1800,
    )

    hive_analysis = SSHOperator(
        task_id="hive_analysis",
        ssh_conn_id="hadoop_ssh",
        command=r"""
set -Eeuo pipefail

export JAVA_HOME=/opt/java/openjdk
export HADOOP_HOME=/opt/hadoop
export HIVE_HOME=/opt/hive
export PATH="$JAVA_HOME/bin:$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$HIVE_HOME/bin:$PATH"

ANALYSIS_DIR="/tmp/hive-analysis"

# Verify analysis scripts
test -d "$ANALYSIS_DIR"

SCRIPTS=(
    "$ANALYSIS_DIR/01_time_analysis.hql"
    "$ANALYSIS_DIR/02_bike_type_analysis.hql"
    "$ANALYSIS_DIR/03_user_type_analysis.hql"
    "$ANALYSIS_DIR/04_station_analysis.hql"
    "$ANALYSIS_DIR/05_station_pairs_analysis.hql"
)

# Execute five Hive analysis scripts
for SCRIPT in "${SCRIPTS[@]}"; do
    test -r "$SCRIPT"
    echo "=================================="
    echo "Running: $(basename "$SCRIPT")"
    echo "=================================="
    hive -f "$SCRIPT"
done

echo "HIVE_ANALYSIS_SUCCESS"
""",
        cmd_timeout=3600,
    )

    check_ssh >> check_hdfs >> sqoop_import >> [hive_clean, pig_clean]
    hive_clean >> hive_analysis
