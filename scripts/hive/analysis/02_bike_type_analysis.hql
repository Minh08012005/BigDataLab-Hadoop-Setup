-- ============================================
-- Citi Bike - Bike Type Analysis with Hive
-- Input: citibike.citibike_trips_cleaned
-- Purpose: Count trips and percentage by bike type
-- ============================================

USE citibike;

WITH bike_counts AS (
    SELECT
        rideable_type,
        COUNT(*) AS total_trips
    FROM citibike_trips_cleaned
    GROUP BY rideable_type
)

SELECT
    rideable_type,
    total_trips,
    ROUND(total_trips * 100.0 / SUM(total_trips) OVER (), 2) AS percentage
FROM bike_counts
ORDER BY total_trips DESC;