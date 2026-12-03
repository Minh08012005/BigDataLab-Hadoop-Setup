
from datetime import datetime

from airflow.sdk import DAG, task


with DAG(
    dag_id="test_airflow_nhom6",
    start_date=datetime(2024, 1, 1),
    schedule=None,
    catchup=False,
    tags=["nhom6", "setup"],
):

    @task
    def hello_airflow():
        print("Airflow Nhom 6 - Setup thanh cong!")
        return "SUCCESS"

    hello_airflow()
