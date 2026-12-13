
FROM minh119962/bigdataLab-hadoop:3.3.6

# Download and install official Apache Hive 3.1.3
RUN set -eux; \
    curl -fSL \
    https://archive.apache.org/dist/hive/hive-3.1.3/apache-hive-3.1.3-bin.tar.gz \
    -o /tmp/apache-hive-3.1.3-bin.tar.gz; \
    echo "0c9b6a6359a7341b6029cc9347435ee7b379f93846f779d710b13f795b54bb16  /tmp/apache-hive-3.1.3-bin.tar.gz" \
    | sha256sum -c -; \
    tar -xzf /tmp/apache-hive-3.1.3-bin.tar.gz -C /opt; \
    rm -rf /opt/hive; \
    mv /opt/apache-hive-3.1.3-bin /opt/hive; \
    rm -f /tmp/apache-hive-3.1.3-bin.tar.gz

# Add PostgreSQL JDBC driver for Hive Metastore and Sqoop
COPY drivers/postgresql-42.2.27.jar /opt/hive/lib/postgresql-42.2.27.jar

# Configure JDBC driver and Airflow SSH user
RUN set -eux; \
    rm -f /opt/hive/lib/postgresql-9.4.1208.jre7.jar; \
    mkdir -p /opt/sqoop/lib; \
    cp /opt/hive/lib/postgresql-42.2.27.jar /opt/sqoop/lib/postgresql-42.2.27.jar; \
    (id airflow-runner >/dev/null 2>&1 || useradd --create-home --shell /bin/bash airflow-runner); \
    install -d -o airflow-runner -g airflow-runner -m 0700 /home/airflow-runner/.ssh; \
    chown -R airflow-runner:airflow-runner /home/airflow-runner

# Keep default root startup context for Hadoop initialization
# and runtime-mounted SSH credentials.
