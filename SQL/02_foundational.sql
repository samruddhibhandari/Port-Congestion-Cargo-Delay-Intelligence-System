-- PURPOSE: Establish baseline KPI values across all dimensions

USE port_intelligence;

-- PORT RELIABILITY SCORE — ALL PORTS RANKED
-- Business question: Which ports are most and least reliable globally?

SELECT
    p.port_name,
    p.country,
    p.region,
    p.infrastructure_tier,
    COUNT(v.voyage_id)                                         AS total_arrivals,
    SUM(CASE WHEN v.is_delayed = 0 THEN 1 ELSE 0 END)         AS on_time_arrivals,
    SUM(v.is_delayed)                                          AS delayed_arrivals,
    ROUND(
        SUM(CASE WHEN v.is_delayed = 0 THEN 1 ELSE 0 END)
        / COUNT(v.voyage_id) * 100, 2)                         AS reliability_score_pct,
    ROUND(AVG(v.total_delay_hours), 2)                         AS avg_delay_hours
FROM ports p
JOIN voyages v ON p.port_id = v.destination_port_id
GROUP BY p.port_id, p.port_name, p.country, p.region, p.infrastructure_tier
ORDER BY reliability_score_pct DESC;

--  AVERAGE DELAY HOURS BY PORT 
-- Business question: When a port delays how bad is it on average?

SELECT
    p.port_name,
    p.region,
    p.infrastructure_tier,
    COUNT(v.voyage_id)                                              AS delayed_arrivals,
    ROUND(AVG(v.total_delay_hours), 2)                              AS avg_delay_hours,
    ROUND(MIN(v.total_delay_hours), 2)                              AS min_delay_hours,
    ROUND(MAX(v.total_delay_hours), 2)                              AS max_delay_hours,
    ROUND(STDDEV(v.total_delay_hours), 2)                           AS stddev_delay_hours
FROM ports p
JOIN voyages v ON p.port_id = v.destination_port_id
WHERE v.is_delayed = 1
GROUP BY p.port_id, p.port_name, p.region, p.infrastructure_tier
ORDER BY avg_delay_hours DESC;

--  DELAY CATEGORY BREAKDOWN — GLOBAL
-- Business question: What is the single biggest cause of port delays worldwide?

SELECT
    dl.delay_category,
    COUNT(*)                                                AS total_occurrences,
    ROUND(AVG(dl.delay_hours), 2)                           AS avg_delay_hours,
    ROUND(SUM(dl.delay_hours), 2)                           AS total_delay_hours,
    ROUND(COUNT(*) / SUM(COUNT(*)) OVER () * 100, 2)        AS pct_of_all_delays
FROM delay_logs dl
GROUP BY dl.delay_category
ORDER BY total_occurrences DESC;

--  DELAY BY VESSEL TYPE
-- Business question: Do certain vessel types experience more delays?

SELECT
    vs.vessel_type,
    COUNT(v.voyage_id)                                       AS total_voyages,
    SUM(v.is_delayed)                                        AS delayed_voyages,
    ROUND(SUM(v.is_delayed) / COUNT(v.voyage_id) * 100, 2)  AS delay_rate_pct,
    ROUND(AVG(CASE WHEN v.is_delayed = 1
                   THEN v.total_delay_hours END), 2)         AS avg_delay_hours,
    ROUND(MAX(v.total_delay_hours), 2)                       AS worst_delay_hours
FROM vessels vs
JOIN voyages v ON vs.vessel_id = v.vessel_id
GROUP BY vs.vessel_type
ORDER BY avg_delay_hours DESC;

--  CARGO CUSTOMS FRICTION INDEX (CCFI)
-- Business question: Which cargo types face the worst customs delays?

SELECT
    cm.cargo_type,
    COUNT(dl.delay_id)                                       AS customs_delay_events,
    ROUND(AVG(dl.delay_hours), 2)                            AS avg_customs_delay_hrs,
    ROUND(MAX(dl.delay_hours), 2)                            AS worst_customs_delay_hrs,
    ROUND(SUM(dl.delay_hours), 2)                            AS total_customs_delay_hrs
FROM cargo_manifests cm
JOIN voyages v        ON cm.voyage_id    = v.voyage_id
JOIN delay_logs dl    ON v.voyage_id     = dl.voyage_id
WHERE dl.delay_category = 'customs'
GROUP BY cm.cargo_type
ORDER BY avg_customs_delay_hrs DESC;

--  TOP 10 WORST PERFORMING ROUTES
-- Business question: Which specific shipping lanes are most delay-prone?

SELECT
    p1.port_name                                             AS origin_port,
    p2.port_name                                             AS destination_port,
    p1.region                                                AS origin_region,
    p2.region                                                AS destination_region,
    COUNT(v.voyage_id)                                       AS total_voyages,
    SUM(v.is_delayed)                                        AS delayed_voyages,
    ROUND(AVG(v.total_delay_hours), 2)                       AS avg_delay_hours,
    ROUND(MAX(v.total_delay_hours), 2)                       AS worst_delay_hours
FROM voyages v
JOIN ports p1 ON v.origin_port_id      = p1.port_id
JOIN ports p2 ON v.destination_port_id = p2.port_id
WHERE v.is_delayed = 1
GROUP BY v.origin_port_id, v.destination_port_id,
         p1.port_name, p2.port_name,
         p1.region, p2.region
HAVING COUNT(v.voyage_id) >= 3
ORDER BY avg_delay_hours DESC
LIMIT 10;

--  PORT EVENT IMPACT SCORE (PEIS)
-- Business question: Which disruption type causes the most damage?

SELECT
    pe.event_type,
    COUNT(*)                                                 AS total_events,
    ROUND(AVG(pe.impact_hours), 2)                           AS avg_impact_hours,
    ROUND(SUM(pe.impact_hours), 2)                           AS total_impact_hours,
    ROUND(MAX(pe.impact_hours), 2)                           AS worst_single_event_hours
FROM port_events pe
GROUP BY pe.event_type
ORDER BY total_impact_hours DESC;