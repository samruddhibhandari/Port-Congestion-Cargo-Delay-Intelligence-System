-- PURPOSE: Validating data integrity before any analysis begins

USE port_intelligence;

-- ROW COUNT AUDIT
-- purpose: Confirm all 6 tables loaded correctly

SELECT 'ports'            AS table_name, COUNT(*) AS row_count FROM ports
UNION ALL
SELECT 'vessels',                         COUNT(*)              FROM vessels
UNION ALL
SELECT 'voyages',                         COUNT(*)              FROM voyages
UNION ALL
SELECT 'delay_logs',                      COUNT(*)              FROM delay_logs
UNION ALL
SELECT 'cargo_manifests',                 COUNT(*)              FROM cargo_manifests
UNION ALL
SELECT 'port_events',                     COUNT(*)              FROM port_events;

--  GLOBAL DELAY RATE SANITY CHECK
-- Business purpose: Establish the baseline — what % of all voyages
-- experience a delay? 

SELECT
    COUNT(*)                                              AS total_voyages,
    SUM(is_delayed)                                       AS total_delayed,
    COUNT(*) - SUM(is_delayed)                            AS total_on_time,
    ROUND(SUM(is_delayed) / COUNT(*) * 100, 2)            AS delay_rate_pct,
    ROUND(AVG(total_delay_hours), 2)                      AS avg_delay_all_voyages,
    ROUND(AVG(CASE WHEN is_delayed = 1
                   THEN total_delay_hours END), 2)        AS avg_delay_delayed_only,
    ROUND(MAX(total_delay_hours), 2)                      AS worst_single_delay_hours
FROM voyages;

--  REFERENTIAL INTEGRITY CHECK
-- Business purpose: Confirm no orphaned records exist across
-- all foreign key relationships.

SELECT
    'voyages → vessels (broken)'        AS check_name,
    COUNT(*)                            AS broken_records
FROM voyages v
LEFT JOIN vessels vs ON v.vessel_id = vs.vessel_id
WHERE vs.vessel_id IS NULL

UNION ALL

SELECT
    'voyages → origin port (broken)',
    COUNT(*)
FROM voyages v
LEFT JOIN ports p ON v.origin_port_id = p.port_id
WHERE p.port_id IS NULL

UNION ALL

SELECT
    'voyages → destination port (broken)',
    COUNT(*)
FROM voyages v
LEFT JOIN ports p ON v.destination_port_id = p.port_id
WHERE p.port_id IS NULL

UNION ALL

SELECT
    'delay_logs → voyages (broken)',
    COUNT(*)
FROM delay_logs d
LEFT JOIN voyages v ON d.voyage_id = v.voyage_id
WHERE v.voyage_id IS NULL

UNION ALL

SELECT
    'cargo_manifests → voyages (broken)',
    COUNT(*)
FROM cargo_manifests cm
LEFT JOIN voyages v ON cm.voyage_id = v.voyage_id
WHERE v.voyage_id IS NULL

UNION ALL

SELECT
    'port_events → ports (broken)',
    COUNT(*)
FROM port_events pe
LEFT JOIN ports p ON pe.port_id = p.port_id
WHERE p.port_id IS NULL;