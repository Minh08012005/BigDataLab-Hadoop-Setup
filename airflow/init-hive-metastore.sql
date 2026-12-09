
-- Create PostgreSQL user for Hive Metastore
CREATE ROLE student WITH LOGIN PASSWORD 'student123';

-- Create database for Hive Metastore
CREATE DATABASE hive_metastore OWNER student;
