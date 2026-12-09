
-- ============================================
-- Citi Bike Data Cleaning - Apache Pig
-- Input: Sqoop data on HDFS (TAB-delimited)
-- Output: /processed/citibike/pig_cleaned
-- ============================================

raw = LOAD '/raw/citibike/sqoop/lan_20261209_175245/part-m-00000'
USING PigStorage('\t')
AS (
    ride_id:chararray,
    rideable_type:chararray,
    started_at:chararray,
    ended_at:chararray,
    start_station_name:chararray,
    start_station_id:chararray,
    end_station_name:chararray,
    end_station_id:chararray,
    start_lat:chararray,
    start_lng:chararray,
    end_lat:chararray,
    end_lng:chararray,
    member_casual:chararray
);

-- Parse coordinates
typed = FOREACH raw GENERATE
    ride_id,
    rideable_type,
    started_at,
    ended_at,
    start_station_name,
    start_station_id,
    end_station_name,
    end_station_id,
    (double)start_lat AS start_lat,
    (double)start_lng AS start_lng,
    (double)end_lat AS end_lat,
    (double)end_lng AS end_lng,
    member_casual;

-- Filter valid records
cleaned = FILTER typed BY
    ride_id IS NOT NULL AND ride_id != '' AND
    rideable_type IS NOT NULL AND rideable_type != '' AND
    started_at IS NOT NULL AND ended_at IS NOT NULL AND
    ToDate(started_at, 'yyyy-MM-dd HH:mm:ss.SSS') IS NOT NULL AND
    ToDate(ended_at, 'yyyy-MM-dd HH:mm:ss.SSS') IS NOT NULL AND
    ToDate(ended_at, 'yyyy-MM-dd HH:mm:ss.SSS') >
        ToDate(started_at, 'yyyy-MM-dd HH:mm:ss.SSS') AND
    (member_casual == 'member' OR member_casual == 'casual') AND
    start_lat IS NOT NULL AND start_lat >= -90 AND start_lat <= 90 AND
    start_lng IS NOT NULL AND start_lng >= -180 AND start_lng <= 180 AND
    end_lat IS NOT NULL AND end_lat >= -90 AND end_lat <= 90 AND
    end_lng IS NOT NULL AND end_lng >= -180 AND end_lng <= 180;

-- Save cleaned data
STORE cleaned INTO '/processed/citibike/pig_cleaned'
USING PigStorage('\t');
