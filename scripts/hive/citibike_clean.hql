
-- Initialize Hive database
CREATE DATABASE IF NOT EXISTS citibike;

USE citibike;



-- ============================================
-- Citi Bike Data Cleaning - Apache Hive
-- Input: Sqoop data on HDFS
-- Output: /processed/citibike/hive_cleaned
-- ============================================

CREATE EXTERNAL TABLE IF NOT EXISTS citibike.citibike_trips_raw (
    ride_id STRING,
    rideable_type STRING,
    started_at STRING,
    ended_at STRING,
    start_station_name STRING,
    start_station_id STRING,
    end_station_name STRING,
    end_station_id STRING,
    start_lat STRING,
    start_lng STRING,
    end_lat STRING,
    end_lng STRING,
    member_casual STRING
)
ROW FORMAT DELIMITED
FIELDS TERMINATED BY '\t'
STORED AS TEXTFILE
LOCATION '${hivevar:INPUT_HDFS_PATH}';

-- Update LOCATION even when the external table already exists.
ALTER TABLE citibike.citibike_trips_raw
SET LOCATION '${hivevar:INPUT_HDFS_PATH}';

CREATE EXTERNAL TABLE IF NOT EXISTS citibike.citibike_trips_cleaned (
    ride_id STRING,
    rideable_type STRING,
    started_at STRING,
    ended_at STRING,
    start_station_name STRING,
    start_station_id STRING,
    end_station_name STRING,
    end_station_id STRING,
    start_lat DOUBLE,
    start_lng DOUBLE,
    end_lat DOUBLE,
    end_lng DOUBLE,
    member_casual STRING
)
ROW FORMAT DELIMITED
FIELDS TERMINATED BY '\t'
STORED AS TEXTFILE
LOCATION '/processed/citibike/hive_cleaned';

INSERT OVERWRITE TABLE citibike.citibike_trips_cleaned
SELECT
    ride_id,
    rideable_type,
    started_at,
    ended_at,
    start_station_name,
    start_station_id,
    end_station_name,
    end_station_id,
    CAST(start_lat AS DOUBLE),
    CAST(start_lng AS DOUBLE),
    CAST(end_lat AS DOUBLE),
    CAST(end_lng AS DOUBLE),
    member_casual
FROM citibike.citibike_trips_raw
WHERE
    ride_id IS NOT NULL AND ride_id != ''
    AND rideable_type IS NOT NULL AND rideable_type != ''
    AND started_at IS NOT NULL AND ended_at IS NOT NULL
    AND unix_timestamp(started_at, 'yyyy-MM-dd HH:mm:ss.SSS') IS NOT NULL
    AND unix_timestamp(ended_at, 'yyyy-MM-dd HH:mm:ss.SSS') IS NOT NULL
    AND unix_timestamp(ended_at, 'yyyy-MM-dd HH:mm:ss.SSS')
        > unix_timestamp(started_at, 'yyyy-MM-dd HH:mm:ss.SSS')
    AND member_casual IN ('member', 'casual')
    AND CAST(start_lat AS DOUBLE) BETWEEN -90 AND 90
    AND CAST(start_lng AS DOUBLE) BETWEEN -180 AND 180
    AND CAST(end_lat AS DOUBLE) BETWEEN -90 AND 90
    AND CAST(end_lng AS DOUBLE) BETWEEN -180 AND 180;
