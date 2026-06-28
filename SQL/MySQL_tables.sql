-- ─────────────────────────────────────────
-- PORT CONGESTION & CARGO DELAY INTELLIGENCE
-- SCHEMA — MySQL
-- ─────────────────────────────────────────

CREATE DATABASE IF NOT EXISTS port_intelligence;
USE port_intelligence;

-- TABLE 1: PORTS
CREATE TABLE IF NOT EXISTS ports (
    port_id            INT PRIMARY KEY,
    port_name          VARCHAR(100) NOT NULL,
    country            VARCHAR(50)  NOT NULL,
    region             VARCHAR(50)  NOT NULL,
    infrastructure_tier TINYINT     NOT NULL,
    capacity_TEU       INT          NOT NULL,
    base_delay_hours   DECIMAL(5,2) NOT NULL
);

-- TABLE 2: VESSELS
CREATE TABLE IF NOT EXISTS vessels (
    vessel_id    INT PRIMARY KEY,
    vessel_name  VARCHAR(100) NOT NULL,
    vessel_type  VARCHAR(50)  NOT NULL,
    capacity_TEU INT          NOT NULL,
    flag_country VARCHAR(50)  NOT NULL,
    build_year   YEAR         NOT NULL
);

-- TABLE 3: VOYAGES
CREATE TABLE IF NOT EXISTS voyages (
    voyage_id            INT PRIMARY KEY,
    vessel_id            INT          NOT NULL,
    origin_port_id       INT          NOT NULL,
    destination_port_id  INT          NOT NULL,
    scheduled_arrival    DATETIME     NOT NULL,
    actual_arrival       DATETIME     NOT NULL,
    total_delay_hours    DECIMAL(8,2) NOT NULL,
    is_delayed           TINYINT(1)   NOT NULL,
    quarter              VARCHAR(10)  NOT NULL,
    FOREIGN KEY (vessel_id)           REFERENCES vessels(vessel_id),
    FOREIGN KEY (origin_port_id)      REFERENCES ports(port_id),
    FOREIGN KEY (destination_port_id) REFERENCES ports(port_id)
);

-- TABLE 4: DELAY LOGS
CREATE TABLE IF NOT EXISTS delay_logs (
    delay_id       INT PRIMARY KEY,
    voyage_id      INT          NOT NULL,
    delay_category VARCHAR(50)  NOT NULL,
    delay_hours    DECIMAL(8,2) NOT NULL,
    recorded_date  DATE         NOT NULL,
    FOREIGN KEY (voyage_id) REFERENCES voyages(voyage_id)
);

-- TABLE 5: CARGO MANIFESTS
CREATE TABLE IF NOT EXISTS cargo_manifests (
    manifest_id       INT PRIMARY KEY,
    voyage_id         INT            NOT NULL,
    cargo_type        VARCHAR(50)    NOT NULL,
    quantity_TEU      INT            NOT NULL,
    declared_value_USD DECIMAL(15,2) NOT NULL,
    FOREIGN KEY (voyage_id) REFERENCES voyages(voyage_id)
);

-- TABLE 6: PORT EVENTS
CREATE TABLE IF NOT EXISTS port_events (
    event_id     INT PRIMARY KEY,
    port_id      INT          NOT NULL,
    event_date   DATE         NOT NULL,
    event_type   VARCHAR(50)  NOT NULL,
    impact_hours DECIMAL(8,2) NOT NULL,
    description  VARCHAR(200) NOT NULL,
    FOREIGN KEY (port_id) REFERENCES ports(port_id)
);