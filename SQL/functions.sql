-- PURPOSE: Advanced analytical layer using window functions

USE port_intelligence;

-- RANK PORTS BY DELAY WITHIN EACH REGION
-- Business question: Who is the worst performer in each region?

SELECT
    region,
    port_name,
    country,
    infrastructure_tier,
    total_arrivals,
    avg_delay_hrs,
    reliability_score_pct,
    RANK() OVER (
        PARTITION BY region
        ORDER BY avg_delay_hrs DESC
    )                                                        AS rank_within_region,
    RANK() OVER (
        ORDER BY avg_delay_hrs DESC
    )                                                        AS global_rank
FROM (
    SELECT
        p.region,
        p.port_name,
        p.country,
        p.infrastructure_tier,
        COUNT(v.voyage_id)                                   AS total_arrivals,
        ROUND(AVG(CASE WHEN v.is_delayed = 1
                       THEN v.total_delay_hours END), 2)     AS avg_delay_hrs,
        ROUND(SUM(CASE WHEN v.is_delayed = 0
                       THEN 1 ELSE 0 END)
              / COUNT(v.voyage_id) * 100, 2)                 AS reliability_score_pct
    FROM ports p
    JOIN voyages v ON p.port_id = v.destination_port_id
    GROUP BY p.port_id, p.port_name, p.region,
             p.country, p.infrastructure_tier
) port_stats
ORDER BY region, rank_within_region;

--  TOP 3 DELAY CAUSES PER PORT
-- Business question: What is each port's #1, #2, #3 delay problem?

SELECT
    port_name,
    region,
    delay_category,
    total_occurrences,
    avg_delay_hrs,
    pct_of_port_delays,
    cause_rank
FROM (
    SELECT
        p.port_name,
        p.region,
        dl.delay_category,
        COUNT(dl.delay_id)                                   AS total_occurrences,
        ROUND(AVG(dl.delay_hours), 2)                        AS avg_delay_hrs,
        ROUND(COUNT(dl.delay_id) /
              SUM(COUNT(dl.delay_id)) OVER
              (PARTITION BY p.port_id) * 100, 2)             AS pct_of_port_delays,
        RANK() OVER (
            PARTITION BY p.port_id
            ORDER BY COUNT(dl.delay_id) DESC
        )                                                    AS cause_rank
    FROM ports p
    JOIN voyages v    ON p.port_id   = v.destination_port_id
    JOIN delay_logs dl ON v.voyage_id = dl.voyage_id
    GROUP BY p.port_id, p.port_name, p.region, dl.delay_category
) ranked_causes
WHERE cause_rank <= 3
ORDER BY port_name, cause_rank;

--  QUARTER OVER QUARTER CONGESTION TREND PER PORT
-- Business question: Is each port getting better or worse over time?

SELECT
    port_name,
    region,
    quarter,
    avg_delay_hrs,
    prev_quarter_delay,
    ROUND(avg_delay_hrs - prev_quarter_delay, 2)             AS qoq_change,
    CASE
        WHEN avg_delay_hrs > prev_quarter_delay THEN 'Worsening'
        WHEN avg_delay_hrs < prev_quarter_delay THEN 'Improving'
        ELSE 'Stable'
    END                                                      AS trend
FROM (
    SELECT
        p.port_name,
        p.region,
        v.quarter,
        ROUND(AVG(v.total_delay_hours), 2)                   AS avg_delay_hrs,
        LAG(ROUND(AVG(v.total_delay_hours), 2)) OVER (
            PARTITION BY p.port_id
            ORDER BY v.quarter
        )                                                    AS prev_quarter_delay
    FROM ports p
    JOIN voyages v ON p.port_id = v.destination_port_id
    GROUP BY p.port_id, p.port_name, p.region, v.quarter
) quarterly_stats
WHERE prev_quarter_delay IS NOT NULL
ORDER BY port_name, quarter;

--  CASCADE DELAY DETECTION — DOES DELAY BREED DELAY?
-- Business question: If a vessel is delayed on voyage N,is it more likely to be delayed on voyage N+1?

SELECT
    current_delayed,
    prev_delayed,
    COUNT(*)                                                 AS voyage_count,
    ROUND(COUNT(*) / SUM(COUNT(*)) OVER () * 100, 2)        AS pct_of_all_pairs
FROM (
    SELECT
        v.voyage_id,
        v.is_delayed                                         AS current_delayed,
        LAG(v.is_delayed) OVER (
            PARTITION BY v.vessel_id
            ORDER BY v.scheduled_arrival
        )                                                    AS prev_delayed
    FROM voyages v
) voyage_pairs
WHERE prev_delayed IS NOT NULL
GROUP BY current_delayed, prev_delayed
ORDER BY prev_delayed DESC, current_delayed DESC;

-- CLASSIFY PORTS INTO DELAY QUARTILES
-- Business question: Which ports are in the danger zone (top 25% worst delays) vs safe zone (bottom 25%)?

SELECT
    port_name,
    country,
    region,
    infrastructure_tier,
    avg_delay_hrs,
    reliability_score_pct,
    delay_quartile,
    CASE delay_quartile
        WHEN 1 THEN 'Q1 — Best (Lowest Delay)'
        WHEN 2 THEN 'Q2 — Above Average'
        WHEN 3 THEN 'Q3 — Below Average'
        WHEN 4 THEN 'Q4 — Worst (Highest Delay)'
    END                                                      AS quartile_label
FROM (
    SELECT
        p.port_name,
        p.country,
        p.region,
        p.infrastructure_tier,
        ROUND(AVG(CASE WHEN v.is_delayed = 1
                       THEN v.total_delay_hours END), 2)     AS avg_delay_hrs,
        ROUND(SUM(CASE WHEN v.is_delayed = 0
                       THEN 1 ELSE 0 END)
              / COUNT(v.voyage_id) * 100, 2)                 AS reliability_score_pct,
        NTILE(4) OVER (
            ORDER BY AVG(CASE WHEN v.is_delayed = 1
                              THEN v.total_delay_hours END)
        )                                                    AS delay_quartile
    FROM ports p
    JOIN voyages v ON p.port_id = v.destination_port_id
    GROUP BY p.port_id, p.port_name, p.country,
             p.region, p.infrastructure_tier
) quartile_stats
ORDER BY delay_quartile, avg_delay_hrs;

--  RUNNING TOTAL DELAY HOURS PER PORT ACROSS 2 YEARS
-- Business question: How does cumulative delay damage accumulate over time for each port?

SELECT
    port_name,
    region,
    quarter,
    quarterly_delay_hrs,
    SUM(quarterly_delay_hrs) OVER (
        PARTITION BY port_name
        ORDER BY quarter
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    )                                                        AS running_total_delay_hrs,
    RANK() OVER (
        PARTITION BY quarter
        ORDER BY quarterly_delay_hrs DESC
    )                                                        AS rank_that_quarter
FROM (
    SELECT
        p.port_name,
        p.region,
        v.quarter,
        ROUND(SUM(v.total_delay_hours), 2)                   AS quarterly_delay_hrs
    FROM ports p
    JOIN voyages v ON p.port_id = v.destination_port_id
    GROUP BY p.port_id, p.port_name, p.region, v.quarter
) quarterly_totals
ORDER BY port_name, quarter;

--  EACH VESSEL'S SINGLE WORST VOYAGE
-- Window function: ROW_NUMBER() OVER (PARTITION BY vessel)
-- Business question: What was the worst delay ever experienced
-- by each vessel and where did it happen?

SELECT
    vessel_name,
    vessel_type,
    flag_country,
    origin_port,
    destination_port,
    scheduled_arrival,
    total_delay_hours,
    quarter
FROM (
    SELECT
        vs.vessel_name,
        vs.vessel_type,
        vs.flag_country,
        p1.port_name                                         AS origin_port,
        p2.port_name                                         AS destination_port,
        v.scheduled_arrival,
        v.total_delay_hours,
        v.quarter,
        ROW_NUMBER() OVER (
            PARTITION BY v.vessel_id
            ORDER BY v.total_delay_hours DESC
        )                                                    AS rn
    FROM voyages v
    JOIN vessels vs ON v.vessel_id           = vs.vessel_id
    JOIN ports   p1 ON v.origin_port_id      = p1.port_id
    JOIN ports   p2 ON v.destination_port_id = p2.port_id
    WHERE v.is_delayed = 1
) worst_voyages
WHERE rn = 1
ORDER BY total_delay_hours DESC
LIMIT 20;