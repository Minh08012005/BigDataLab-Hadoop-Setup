FROM minh119962/bigdatalab-hadoop:3.3.6

# Add PostgreSQL JDBC driver for Hive Metastore
COPY drivers/postgresql-42.2.27.jar /opt/hive/lib/

# Remove outdated PostgreSQL JDBC driver
RUN rm -f /opt/hive/lib/postgresql-9.4.1208.jre7.jar

