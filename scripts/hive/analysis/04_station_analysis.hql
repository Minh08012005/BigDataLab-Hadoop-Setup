-- ============================================
-- Citi Bike - Top Stations Analysis with Hive
-- Purpose: Top 10 start and end stations
-- ============================================

USE citibike;

-- 1. Top 10 start stations
SELECT
    COALESCE(
        NULLIF(TRIM(start_station_id), ''),
        CONCAT('NAME:', TRIM(start_station_name))
    ) AS station_key,
    MAX(NULLIF(TRIM(start_station_name), '')) AS station_name,
    COUNT(*) AS total_trips
FROM citibike_trips_cleaned
WHERE
    (start_station_id IS NOT NULL AND TRIM(start_station_id) <> '')
    OR
    (start_station_name IS NOT NULL AND TRIM(start_station_name) <> '')
GROUP BY
    COALESCE(
        NULLIF(TRIM(start_station_id), ''),
        CONCAT('NAME:', TRIM(start_station_name))
    )
ORDER BY total_trips DESC
LIMIT 10;

-- 2. Top 10 end stations
SELECT
    COALESCE(
        NULLIF(TRIM(end_station_id), ''),
        CONCAT('NAME:', TRIM(end_station_name))
    ) AS station_key,
    MAX(NULLIF(TRIM(end_station_name), '')) AS station_name,
    COUNT(*) AS total_trips
FROM citibike_trips_cleaned
WHERE
    (end_station_id IS NOT NULL AND TRIM(end_station_id) <> '')
    OR
    (end_station_name IS NOT NULL AND TRIM(end_station_name) <> '')
GROUP BY
    COALESCE(
        NULLIF(TRIM(end_station_id), ''),
        CONCAT('NAME:', TRIM(end_station_name))
    )
ORDER BY total_trips DESC
LIMIT 10;