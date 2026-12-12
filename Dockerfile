
FROM minh119962/bigdatalab-hadoop:3.3.6

# Download official Apache Hive 3.1.3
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

# Add PostgreSQL JDBC driver for Hive Metastore
COPY drivers/postgresql-42.2.27.jar /opt/hive/lib/

# Remove outdated PostgreSQL JDBC driver
RUN rm -f /opt/hive/lib/postgresql-9.4.1208.jre7.jar
