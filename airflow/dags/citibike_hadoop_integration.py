
from datetime import datetime

from airflow import DAG
from airflow.providers.ssh.operators.ssh import SSHOperator


with DAG(
    dag_id="citibike_hadoop_integration",
    description="Test Airflow SSH integration with Hadoop 3.3.6",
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
        command="""
        export JAVA_HOME=/opt/java/openjdk
        export HADOOP_HOME=/opt/hadoop
        export PATH=$JAVA_HOME/bin:$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$PATH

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
set -e
export JAVA_HOME=/opt/java/openjdk
export HADOOP_HOME=/opt/hadoop
export PATH=$JAVA_HOME/bin:$HADOOP_HOME/bin:$HADOOP_HOME/sbin:/opt/sqoop/bin:$PATH

RUN_ID="{{ ts_nodash }}_{{ ti.try_number }}"
DEST="/raw/citibike/sqoop/airflow_${RUN_ID}"

echo "Sqoop destination: $DEST"

hdfs dfs -mkdir -p /raw/citibike/sqoop

sqoop import \
  --connect jdbc:postgresql://citibike-postgres:5432/citibike \
  --username student \
  --password-file file:///home/airflow-runner/.sqoop-password \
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


    check_ssh >> check_hdfs >> sqoop_import
