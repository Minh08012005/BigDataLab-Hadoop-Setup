FROM minh119962/bigdatalab-hadoop:3.3.6

# PostgreSQL JDBC driver for Hive Metastore and Sqoop.
COPY drivers/postgresql-42.2.27.jar /opt/hive/lib/postgresql-42.2.27.jar

RUN rm -f /opt/hive/lib/postgresql-9.4.1208.jre7.jar \
    && mkdir -p /opt/sqoop/lib \
    && cp /opt/hive/lib/postgresql-42.2.27.jar /opt/sqoop/lib/postgresql-42.2.27.jar \
    && (id airflow-runner >/dev/null 2>&1 || useradd --create-home --shell /bin/bash airflow-runner) \
    && install -d -o airflow-runner -g airflow-runner -m 0700 /home/airflow-runner/.ssh \
    && chown -R airflow-runner:airflow-runner /home/airflow-runner

# The image keeps its default root startup context so the startup script can
# initialize Hadoop and install runtime-mounted credentials with safe ownership.
