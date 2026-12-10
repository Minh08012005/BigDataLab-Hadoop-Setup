-- ============================================
-- Citi Bike - Time Analysis with Apache Pig
-- Input: /processed/citibike/pig_cleaned
-- Purpose: Count trips by month, day and hour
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

-- 1. Trips by month
month_group = GROUP raw BY SUBSTRING(started_at, 0, 7);
month_result = FOREACH month_group GENERATE
    group AS ride_month,
    COUNT(raw) AS total_trips;
month_ordered = ORDER month_result BY ride_month;
DUMP month_ordered;

-- 2. Trips by day
day_group = GROUP raw BY SUBSTRING(started_at, 0, 10);
day_result = FOREACH day_group GENERATE
    group AS ride_date,
    COUNT(raw) AS total_trips;
day_ordered = ORDER day_result BY ride_date;
DUMP day_ordered;

-- 3. Trips by hour
hour_group = GROUP raw BY SUBSTRING(started_at, 11, 13);
hour_result = FOREACH hour_group GENERATE
    group AS ride_hour,
    COUNT(raw) AS total_trips;
hour_ordered = ORDER hour_result BY ride_hour;
DUMP hour_ordered;