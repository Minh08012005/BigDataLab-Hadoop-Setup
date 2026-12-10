-- ============================================
-- Citi Bike - Station Pair Analysis with Hive
-- Purpose: Top 20 most popular start-end pairs
-- ============================================

USE citibike;

SELECT
    COALESCE(
        NULLIF(TRIM(start_station_id), ''),
        CONCAT('NAME:', TRIM(start_station_name))
    ) AS start_station_key,

    MAX(NULLIF(TRIM(start_station_name), '')) AS start_station_name,

    COALESCE(
        NULLIF(TRIM(end_station_id), ''),
        CONCAT('NAME:', TRIM(end_station_name))
    ) AS end_station_key,

    MAX(NULLIF(TRIM(end_station_name), '')) AS end_station_name,

    COUNT(*) AS total_trips

FROM citibike_trips_cleaned

WHERE
    (
        (start_station_id IS NOT NULL AND TRIM(start_station_id) <> '')
        OR
        (start_station_name IS NOT NULL AND TRIM(start_station_name) <> '')
    )
    AND
    (
        (end_station_id IS NOT NULL AND TRIM(end_station_id) <> '')
        OR
        (end_station_name IS NOT NULL AND TRIM(end_station_name) <> '')
    )

GROUP BY
    COALESCE(
        NULLIF(TRIM(start_station_id), ''),
        CONCAT('NAME:', TRIM(start_station_name))
    ),
    COALESCE(
        NULLIF(TRIM(end_station_id), ''),
        CONCAT('NAME:', TRIM(end_station_name))
    )

ORDER BY total_trips DESC
LIMIT 20;