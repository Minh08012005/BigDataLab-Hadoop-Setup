-- ============================================
-- Citi Bike - Bike Type Analysis with Apache Pig
-- Input: /processed/citibike/pig_cleaned
-- Purpose: Count trips by bike type
-- ============================================

raw = LOAD '/processed/citibike/pig_cleaned/part-m-*'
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

bike_group = GROUP raw BY rideable_type;

bike_result = FOREACH bike_group GENERATE
    group AS rideable_type,
    COUNT(raw) AS total_trips;

bike_ordered = ORDER bike_result BY total_trips DESC;

DUMP bike_ordered;