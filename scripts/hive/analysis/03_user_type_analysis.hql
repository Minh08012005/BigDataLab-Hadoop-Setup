-- ============================================
-- Citi Bike - User Type Analysis with Hive
-- Input: citibike.citibike_trips_cleaned
-- Purpose: Compare Member and Casual usage
-- ============================================

USE citibike;

WITH user_stats AS (
    SELECT
        member_casual,
        COUNT(*) AS total_trips,
        AVG(
            unix_timestamp(ended_at) - unix_timestamp(started_at)
        ) AS avg_duration,
        MIN(
            unix_timestamp(ended_at) - unix_timestamp(started_at)
        ) AS min_duration,
        MAX(
            unix_timestamp(ended_at) - unix_timestamp(started_at)
        ) AS max_duration
    FROM citibike_trips_cleaned
    GROUP BY member_casual
)

SELECT
    member_casual,
    total_trips,
    ROUND(total_trips * 100.0 / SUM(total_trips) OVER (), 2) AS percentage,
    ROUND(avg_duration, 2) AS avg_duration_seconds,
    min_duration AS min_duration_seconds,
    max_duration AS max_duration_seconds
FROM user_stats
ORDER BY total_trips DESC;