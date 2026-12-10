-- ============================================
-- Citi Bike - Time Analysis
-- Input: citibike.citibike_trips_cleaned
-- Purpose:
--   1. Count trips by month
--   2. Count trips by day
--   3. Count trips by hour of day
-- ============================================

USE citibike;

-- 1. Number of trips by month
SELECT
    SUBSTR(started_at, 1, 7) AS ride_month,
    COUNT(*) AS total_trips
FROM citibike_trips_cleaned
GROUP BY SUBSTR(started_at, 1, 7)
ORDER BY ride_month;

-- 2. Number of trips by day
SELECT
    SUBSTR(started_at, 1, 10) AS ride_date,
    COUNT(*) AS total_trips
FROM citibike_trips_cleaned
GROUP BY SUBSTR(started_at, 1, 10)
ORDER BY ride_date;

-- 3. Number of trips by hour of day
SELECT
    SUBSTR(started_at, 12, 2) AS ride_hour,
    COUNT(*) AS total_trips
FROM citibike_trips_cleaned
GROUP BY SUBSTR(started_at, 12, 2)
ORDER BY ride_hour;
