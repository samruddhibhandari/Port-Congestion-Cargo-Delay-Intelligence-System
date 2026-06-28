-- PURPOSE: complex CTE analysis

USE port_intelligence;

--  CHRONICALLY CONGESTED PORTS
-- Business question: Which ports are structurally broken vs just having a bad quarter?

SELECT
    port_name,
    region,
    infrastructure_tier,
    COUNT(quarter)                          AS quarters_in_top25_worst,
    ROUND(AVG(avg_delay_hrs), 2)            AS overall_avg_delay_hrs,
    ROUND(MIN(avg_delay_hrs), 2)            AS best_quarter_delay_hrs,
    ROUND(MAX(avg_delay_hrs), 2)            AS worst_quarter_delay_hrs
FROM (
    SELECT
        p.port_id,
        p.port_name,
        p.region,
        p.infrastructure_tier,
        v.quarter,
        ROUND(AVG(v.total_delay_hours), 2)  AS avg_delay_hrs,
        NTILE(4) OVER (
            PARTITION BY v.quarter
            ORDER BY AVG(v.total_delay_hours) DESC
        )                                   AS delay_quartile
    FROM ports p
    JOIN voyages v ON p.port_id = v.destination_port_id
    GROUP BY p.port_id, p.port_name, p.region,
             p.infrastructure_tier, v.quarter
) quarterly_ranked
WHERE delay_quartile = 1
GROUP BY port_id, port_name, region, infrastructure_tier
HAVING COUNT(quarter) >= 5
ORDER BY overall_avg_delay_hrs DESC;

--  CASCADE DELAY RATE — FULL CALCULATION
-- Business question: What % of delays carry forward to the vessel's next voyage?

WITH vessel_voyage_pairs AS (
    SELECT
        v.vessel_id,
        v.voyage_id,
        v.is_delayed                                        AS current_delayed,
        v.scheduled_arrival,
        LAG(v.is_delayed) OVER (
            PARTITION BY v.vessel_id
            ORDER BY v.scheduled_arrival
        )                                                   AS prev_delayed
    FROM voyages v
),
cascade_summary AS (
    SELECT
        COUNT(*)                                            AS total_consecutive_pairs,
        SUM(CASE WHEN prev_delayed = 1
                 AND current_delayed = 1 THEN 1 ELSE 0 END) AS both_delayed,
        SUM(CASE WHEN prev_delayed = 1
                 THEN 1 ELSE 0 END)                         AS prev_was_delayed,
        SUM(CASE WHEN prev_delayed = 0
                 THEN 1 ELSE 0 END)                         AS prev_was_ontime
    FROM vessel_voyage_pairs
    WHERE prev_delayed IS NOT NULL
)
SELECT
    total_consecutive_pairs,
    prev_was_delayed,
    both_delayed,
    ROUND(both_delayed / prev_was_delayed * 100, 2)         AS cascade_delay_rate_pct,
    prev_was_ontime,
    ROUND(both_delayed / total_consecutive_pairs * 100, 2)  AS pct_of_all_pairs_cascaded
FROM cascade_summary;

--  PORT EVENT DOWNSTREAM IMPACT ANALYSIS
-- Business question: When a strike or storm hits a port, how many total vessel-delay-hours does it cause?

WITH event_voyage_impact AS (
    SELECT
        pe.event_id,
        pe.port_id,
        p.port_name,
        p.region,
        pe.event_type,
        pe.event_date,
        pe.impact_hours                                     AS event_impact_hrs,
        COUNT(v.voyage_id)                                  AS affected_voyages,
        ROUND(SUM(v.total_delay_hours), 2)                  AS total_voyage_delay_hrs,
        ROUND(AVG(v.total_delay_hours), 2)                  AS avg_voyage_delay_hrs
    FROM port_events pe
    JOIN ports p ON pe.port_id = p.port_id
    JOIN voyages v
        ON v.destination_port_id = pe.port_id
        AND DATE(v.scheduled_arrival) BETWEEN
            DATE_SUB(pe.event_date, INTERVAL 3 DAY)
            AND DATE_ADD(pe.event_date, INTERVAL 7 DAY)
    WHERE v.is_delayed = 1
    GROUP BY pe.event_id, pe.port_id, p.port_name,
             p.region, pe.event_type,
             pe.event_date, pe.impact_hours
),
ranked_events AS (
    SELECT
        *,
        ROUND(total_voyage_delay_hrs / event_impact_hrs, 2) AS delay_multiplier,
        RANK() OVER (
            ORDER BY total_voyage_delay_hrs DESC
        )                                                   AS impact_rank
    FROM event_voyage_impact
    WHERE affected_voyages > 0
)
SELECT
    impact_rank,
    port_name,
    region,
    event_type,
    event_date,
    event_impact_hrs,
    affected_voyages,
    total_voyage_delay_hrs,
    avg_voyage_delay_hrs,
    delay_multiplier
FROM ranked_events
ORDER BY impact_rank
LIMIT 15;


WITH port_voyage_stats AS (
    SELECT
        p.port_id,
        p.port_name,
        p.country,
        p.region,
        p.infrastructure_tier,
        COUNT(v.voyage_id)                                  AS total_arrivals,
        SUM(CASE WHEN v.is_delayed = 0 THEN 1 ELSE 0 END)  AS on_time_arrivals,
        SUM(v.is_delayed)                                   AS delayed_arrivals,
        ROUND(SUM(CASE WHEN v.is_delayed = 0
                       THEN 1 ELSE 0 END)
              * 100.0 / COUNT(v.voyage_id), 2)              AS prs,
        ROUND(AVG(CASE WHEN v.is_delayed = 1
                       THEN v.total_delay_hours END), 2)    AS adh,
        ROUND(SUM(v.total_delay_hours), 2)                  AS total_delay_hrs
    FROM ports p
    JOIN voyages v ON p.port_id = v.destination_port_id
    GROUP BY p.port_id, p.port_name, p.country,
             p.region, p.infrastructure_tier
),
port_delay_category AS (
    SELECT
        p.port_id,
        dl.delay_category,
        COUNT(*)                                            AS cat_count,
        RANK() OVER (
            PARTITION BY p.port_id
            ORDER BY COUNT(*) DESC
        )                                                   AS cat_rank
    FROM ports p
    JOIN voyages v     ON p.port_id    = v.destination_port_id
    JOIN delay_logs dl ON v.voyage_id  = dl.voyage_id
    GROUP BY p.port_id, dl.delay_category
),
top_delay_cause AS (
    SELECT port_id, delay_category AS top_delay_cause
    FROM port_delay_category
    WHERE cat_rank = 1
),
customs_friction AS (
    SELECT
        p.port_id,
        ROUND(AVG(dl.delay_hours), 2)                       AS ccfi
    FROM ports p
    JOIN voyages v     ON p.port_id    = v.destination_port_id
    JOIN delay_logs dl ON v.voyage_id  = dl.voyage_id
    WHERE dl.delay_category = 'customs'
    GROUP BY p.port_id
),
quarterly_trend AS (
    SELECT
        port_id,
        ROUND(AVG(qoq_change), 2)                           AS avg_qoq_change,
        CASE
            WHEN AVG(qoq_change) > 0 THEN 'Worsening'
            WHEN AVG(qoq_change) < 0 THEN 'Improving'
            ELSE 'Stable'
        END                                                 AS overall_trend
    FROM (
        SELECT
            p.port_id,
            v.quarter,
            AVG(v.total_delay_hours)                        AS avg_delay,
            AVG(v.total_delay_hours) - LAG(AVG(v.total_delay_hours))
                OVER (
                    PARTITION BY p.port_id
                    ORDER BY v.quarter
                )                                           AS qoq_change
        FROM ports p
        JOIN voyages v ON p.port_id = v.destination_port_id
        GROUP BY p.port_id, v.quarter
    ) qoq
    WHERE qoq_change IS NOT NULL
    GROUP BY port_id
),
port_event_impact AS (
    SELECT
        port_id,
        ROUND(SUM(impact_hours), 2)                         AS peis
    FROM port_events
    GROUP BY port_id
)
SELECT
    pvs.port_name,
    pvs.country,
    pvs.region,
    pvs.infrastructure_tier                                 AS tier,
    pvs.total_arrivals,
    pvs.prs                                                 AS reliability_score_pct,
    pvs.adh                                                 AS avg_delay_hrs,
    pvs.total_delay_hrs,
    tdc.top_delay_cause,
    cf.ccfi                                                 AS customs_friction_index,
    qt.avg_qoq_change,
    qt.overall_trend,
    COALESCE(pei.peis, 0)                                   AS port_event_impact_score,
    RANK() OVER (ORDER BY pvs.prs DESC)                     AS global_reliability_rank,
    RANK() OVER (ORDER BY pvs.adh ASC)                      AS global_efficiency_rank
FROM port_voyage_stats    pvs
LEFT JOIN top_delay_cause tdc ON pvs.port_id = tdc.port_id
LEFT JOIN customs_friction cf  ON pvs.port_id = cf.port_id
LEFT JOIN quarterly_trend  qt  ON pvs.port_id = qt.port_id
LEFT JOIN port_event_impact pei ON pvs.port_id = pei.port_id
ORDER BY pvs.adh ASC;

--  WORST ARRIVAL DAY BY PORT
-- Business question: If you had to pick which day of the week to avoid arriving at each port, which day is it and how much worse is it?

WITH day_port_stats AS (
    SELECT
        p.port_name,
        p.region,
        p.infrastructure_tier,
        CASE DAYOFWEEK(v.scheduled_arrival)
            WHEN 1 THEN 'Sunday'
            WHEN 2 THEN 'Monday'
            WHEN 3 THEN 'Tuesday'
            WHEN 4 THEN 'Wednesday'
            WHEN 5 THEN 'Thursday'
            WHEN 6 THEN 'Friday'
            WHEN 7 THEN 'Saturday'
        END                                                 AS arrival_day,
        COUNT(v.voyage_id)                                  AS total_arrivals,
        SUM(v.is_delayed)                                   AS delayed_arrivals,
        ROUND(SUM(v.is_delayed) * 100.0
              / COUNT(v.voyage_id), 2)                      AS delay_rate_pct,
        ROUND(AVG(CASE WHEN v.is_delayed = 1
                       THEN v.total_delay_hours END), 2)    AS avg_delay_hrs
    FROM ports p
    JOIN voyages v ON p.port_id = v.destination_port_id
    GROUP BY p.port_id, p.port_name, p.region,
             p.infrastructure_tier, arrival_day
    HAVING COUNT(v.voyage_id) >= 3
),
ranked_days AS (
    SELECT
        *,
        RANK() OVER (
            PARTITION BY port_name
            ORDER BY avg_delay_hrs DESC
        )                                                   AS day_rank
    FROM day_port_stats
)
SELECT
    port_name,
    region,
    infrastructure_tier,
    arrival_day                                             AS worst_arrival_day,
    total_arrivals,
    delayed_arrivals,
    delay_rate_pct,
    avg_delay_hrs
FROM ranked_days
WHERE day_rank = 1
ORDER BY avg_delay_hrs DESC
LIMIT 15;