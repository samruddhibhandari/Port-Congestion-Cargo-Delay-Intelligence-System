-- PURPOSE: Multi-dimensional analysis — regional patterns, infrastructure impact, seasonal effects, fleet analysis

USE port_intelligence;

--  DELAY ANALYSIS BY REGION
-- Business question: Which global region has the worst port performance?

SELECT
    p.region,
    COUNT(DISTINCT p.port_id)                                AS total_ports,
    COUNT(v.voyage_id)                                       AS total_arrivals,
    SUM(v.is_delayed)                                        AS delayed_arrivals,
    ROUND(SUM(v.is_delayed) / COUNT(v.voyage_id) * 100, 2)  AS delay_rate_pct,
    ROUND(AVG(CASE WHEN v.is_delayed = 1
                   THEN v.total_delay_hours END), 2)         AS avg_delay_hrs_when_delayed,
    ROUND(MAX(v.total_delay_hours), 2)                       AS worst_delay_hrs,
    ROUND(SUM(v.total_delay_hours), 2)                       AS total_delay_hrs
FROM ports p
JOIN voyages v ON p.port_id = v.destination_port_id
GROUP BY p.region
ORDER BY avg_delay_hrs_when_delayed DESC;

--  INFRASTRUCTURE TIER VS DELAY PERFORMANCE
-- Business question: Do Tier 3 ports delay proportionally more than Tier 1 ports? Is the infrastructure gap measurable?

SELECT
    p.infrastructure_tier,
    COUNT(DISTINCT p.port_id)                                AS port_count,
    COUNT(v.voyage_id)                                       AS total_arrivals,
    ROUND(SUM(v.is_delayed) / COUNT(v.voyage_id) * 100, 2)  AS delay_rate_pct,
    ROUND(AVG(CASE WHEN v.is_delayed = 1
                   THEN v.total_delay_hours END), 2)         AS avg_delay_hrs_when_delayed,
    ROUND(AVG(v.total_delay_hours), 2)                       AS avg_delay_all_voyages,
    ROUND(MAX(v.total_delay_hours), 2)                       AS worst_delay_hrs
FROM ports p
JOIN voyages v ON p.port_id = v.destination_port_id
GROUP BY p.infrastructure_tier
ORDER BY p.infrastructure_tier;

--  MONSOON IMPACT ANALYSIS 
-- Business question: How much do delays spike during monsoon season (June–September) for Asia-Pacific ports vs other seasons?

SELECT
    p.region,
    CASE
        WHEN MONTH(v.scheduled_arrival) IN (6, 7, 8, 9)
        THEN 'Monsoon Season (Jun-Sep)'
        ELSE 'Non-Monsoon Season'
    END                                                      AS season,
    COUNT(v.voyage_id)                                       AS total_arrivals,
    SUM(v.is_delayed)                                        AS delayed_arrivals,
    ROUND(SUM(v.is_delayed) / COUNT(v.voyage_id) * 100, 2)  AS delay_rate_pct,
    ROUND(AVG(CASE WHEN v.is_delayed = 1
                   THEN v.total_delay_hours END), 2)         AS avg_delay_hrs
FROM ports p
JOIN voyages v ON p.port_id = v.destination_port_id
WHERE p.region = 'Asia-Pacific'
GROUP BY p.region, season
ORDER BY season DESC;

--  FLAG COUNTRY VS CUSTOMS DELAY
-- Business question: Do vessels flagged in certain countries face longer customs holds than others?

SELECT
    vs.flag_country,
    COUNT(dl.delay_id)                                       AS customs_events,
    ROUND(AVG(dl.delay_hours), 2)                            AS avg_customs_delay_hrs,
    ROUND(MAX(dl.delay_hours), 2)                            AS worst_customs_delay_hrs,
    ROUND(SUM(dl.delay_hours), 2)                            AS total_customs_delay_hrs
FROM vessels vs
JOIN voyages v     ON vs.vessel_id   = v.vessel_id
JOIN delay_logs dl ON v.voyage_id    = dl.voyage_id
WHERE dl.delay_category = 'customs'
GROUP BY vs.flag_country
ORDER BY avg_customs_delay_hrs DESC;

--  PORT EVENT FREQUENCY BY INFRASTRUCTURE TIER
-- Business question: Do lower-tier ports suffer more disruptions,or just worse ones when they happen?

SELECT
    p.infrastructure_tier,
    COUNT(pe.event_id)                                       AS total_events,
    ROUND(AVG(pe.impact_hours), 2)                           AS avg_impact_hrs,
    ROUND(SUM(pe.impact_hours), 2)                           AS total_impact_hrs,
    COUNT(DISTINCT pe.port_id)                               AS ports_affected,
    ROUND(COUNT(pe.event_id) /
          COUNT(DISTINCT pe.port_id), 1)                     AS avg_events_per_port
FROM ports p
JOIN port_events pe ON p.port_id = pe.port_id
GROUP BY p.infrastructure_tier
ORDER BY p.infrastructure_tier;

--  VESSEL AGE VS DELAY RATE
-- Business question: Do older vessels experience more delays?

SELECT
    CASE
        WHEN vs.build_year BETWEEN 2000 AND 2005 THEN '2000-2005'
        WHEN vs.build_year BETWEEN 2006 AND 2010 THEN '2006-2010'
        WHEN vs.build_year BETWEEN 2011 AND 2015 THEN '2011-2015'
        WHEN vs.build_year BETWEEN 2016 AND 2022 THEN '2016-2022'
    END                                                      AS build_era,
    COUNT(DISTINCT vs.vessel_id)                             AS vessel_count,
    COUNT(v.voyage_id)                                       AS total_voyages,
    ROUND(SUM(v.is_delayed) / COUNT(v.voyage_id) * 100, 2)  AS delay_rate_pct,
    ROUND(AVG(CASE WHEN v.is_delayed = 1
                   THEN v.total_delay_hours END), 2)         AS avg_delay_hrs,
    ROUND(AVG(CASE WHEN dl.delay_category = 'equipment_failure'
                   THEN dl.delay_hours END), 2)              AS avg_equipment_delay_hrs
FROM vessels vs
JOIN voyages    v  ON vs.vessel_id = v.vessel_id
LEFT JOIN delay_logs dl ON v.voyage_id = dl.voyage_id
GROUP BY build_era
ORDER BY build_era;