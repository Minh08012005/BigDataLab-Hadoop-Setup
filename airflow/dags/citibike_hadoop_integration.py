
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

    check_ssh >> check_hdfs
