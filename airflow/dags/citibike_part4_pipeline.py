from datetime import datetime, timedelta
from airflow import DAG
from airflow.providers.ssh.operators.ssh import SSHOperator

BASE_ENV = (
    "set -e; "
    "export JAVA_HOME=/opt/java/openjdk HADOOP_HOME=/opt/hadoop HADOOP_CONF_DIR=/opt/hadoop/etc/hadoop "
    "HIVE_HOME=/opt/hive PIG_HOME=/opt/pig; "
    "export PATH=$JAVA_HOME/bin:$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$HIVE_HOME/bin:$PIG_HOME/bin:$PATH; "
    "sed -i 's/\\r$//' /opt/citibike_part4/part3_paths.properties; "
    "set -a; source /opt/citibike_part4/part3_paths.properties; set +a; "
    "[ -n \"$INPUT_HDFS_PATH\" ]"
)

default_args = {
    "owner": "airflow",
    "depends_on_past": False,
    "retries": 1,
    "retry_delay": timedelta(minutes=2),
}

with DAG(
    dag_id="citibike_part4_pipeline",
    default_args=default_args,
    description="Part 4: Validate HDFS -> Clean (Hive & Pig) -> Hive Analysis",
    start_date=datetime(2026, 12, 1),
    schedule=None,
    catchup=False,
    tags=["citibike", "hadoop", "hive", "pig", "part4"],
) as dag:

    validate_hdfs = SSHOperator(
        task_id="validate_hdfs_input",
        ssh_conn_id="hadoop_ssh",
        cmd_timeout=120,
        command=(
            f"{BASE_ENV}; "
            "hdfs dfs -test -e \"$INPUT_HDFS_PATH/_SUCCESS\"; "
            "hdfs dfs -ls -h \"$INPUT_HDFS_PATH\""
        ),
    )

    clean_hive = SSHOperator(
        task_id="clean_citibike_hive",
        ssh_conn_id="hadoop_ssh",
        cmd_timeout=900,
        command=(
            f"{BASE_ENV}; "
            "hive -hivevar INPUT_HDFS_PATH=\"$INPUT_HDFS_PATH\" "
            "-f /opt/citibike_part4/scripts/hive/citibike_clean.hql"
        ),
    )

    clean_pig = SSHOperator(
        task_id="clean_citibike_pig",
        ssh_conn_id="hadoop_ssh",
        cmd_timeout=900,
        command=(
            f"{BASE_ENV}; "
            "pig -param INPUT_HDFS_PATH=\"$INPUT_HDFS_PATH\" "
            "-f /opt/citibike_part4/scripts/pig/citibike_clean.pig"
        ),
    )

    analyze_hive = SSHOperator(
        task_id="analyze_citibike_hive",
        ssh_conn_id="hadoop_ssh",
        cmd_timeout=900,
        command=(
            f"{BASE_ENV}; "
            "for f in /opt/citibike_part4/scripts/hive/analysis/*.hql; do "
            "  echo \"=== Running $f ===\"; "
            "  hive -f \"$f\"; "
            "done"
        ),
    )

    validate_hdfs >> [clean_hive, clean_pig] >> analyze_hive
