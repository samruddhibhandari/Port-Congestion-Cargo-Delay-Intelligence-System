# Port Congestion & Cargo Delay Intelligence System
### A SQL-Based Global Shipping Operations Analysis | MySQL 8.0 | Python | Power BI

![Schema](schema_diagram.png)

---

## Project Overview

The global shipping industry loses an estimated **$60 billion annually** to port delays and supply chain disruptions. While major incidents like the 2021 Suez Canal blockage ($9.6B in 6 days) make headlines, the real cost accumulates quietly — vessel by vessel, port by port, quarter by quarter.

This project builds a **Port Congestion & Cargo Delay Intelligence System** modeled on real-world maritime operations. Using a 6-table normalized MySQL schema, 25,000+ rows of domain-informed operational data, and 28 SQL queries across 5 analytical tiers, the system answers the questions that freight companies, port authorities, and logistics analysts actually care about:

- Which ports are **structurally broken** vs just having a bad quarter?
- What **causes** delays — and does the cause vary by region?
- Do delays **cascade** from one voyage to the next for the same vessel?
- Which port events cause the **highest downstream damage**?
- Is each port **improving or worsening** over time?

---

## Technical Stack

| Component | Technology |
|-----------|-----------|
| Database | MySQL 8.0 |
| Data Generation | Python 3.12 (Faker, Pandas) |
| Query Layer | SQL — CTEs, Window Functions, Subqueries |
| Visualization | Power BI |
| Schema Design | dbdiagram.io |
| Version Control | Git / GitHub |

---

## Database Schema

6 normalized tables with enforced foreign key relationships — designed from scratch to model real port operations.

```
ports ──────────── voyages ──────────── delay_logs
   │                  │
   │                  ├────────────── cargo_manifests
   │
   └── port_events
vessels ────────── voyages
```

### Table Descriptions

| Table | Rows | Description |
|-------|------|-------------|
| `ports` | 30 | Global ports with region, infrastructure tier, capacity |
| `vessels` | 200 | Fleet data — vessel type, flag country, build year |
| `voyages` | 5,062 | Core transactional table — scheduled vs actual arrivals |
| `delay_logs` | 7,221 | Per-cause delay breakdown for each delayed voyage |
| `cargo_manifests` | 12,548 | Cargo type and declared value per voyage |
| `port_events` | 182 | Port-level disruptions — storms, strikes, inspections |

**Total: 25,243 rows across 6 tables**

---

## KPI Framework

Seven KPIs defined before any query was written — mapping every analysis to a measurable business outcome.

| KPI | Definition | Business Purpose |
|-----|-----------|-----------------|
| **Port Reliability Score (PRS)** | On-time arrivals / Total arrivals × 100 | Overall port performance benchmark |
| **Average Delay Hours (ADH)** | Mean delay hours across delayed voyages only | Delay severity when it occurs |
| **Delay Category Share (DCS)** | % of delays per cause per port | Where to intervene |
| **Cascade Delay Rate (CDR)** | % of delays that repeat on vessel's next voyage | Systemic vs isolated delay patterns |
| **Port Event Impact Score (PEIS)** | Total vessel-delay-hours caused per event type | Which disruptions matter most |
| **Cargo Customs Friction Index (CCFI)** | Avg customs delay hours per cargo type | Documentation risk by cargo category |
| **Quarterly Congestion Trend (QCT)** | Quarter-over-quarter change in ADH per port | Leading indicator of port deterioration |

---

## SQL Query Architecture

28 queries organized across 5 analytical tiers — from data validation through complex CTE business logic.

### Tier 1 — Data Validation (3 queries)
Referential integrity checks, row count audit, global delay rate baseline.
> *"Never run analysis on unvalidated data."*

### Tier 2 — Foundational Analysis (7 queries)
Port Reliability Score ranking, Average Delay Hours by port, Delay Category Share globally, vessel type analysis, Cargo Customs Friction Index, worst routes, Port Event Impact Score.

### Tier 3 — Intermediate Aggregations (6 queries)
Regional performance comparison, infrastructure tier gap analysis, monsoon impact quantification, flag country vs customs delay, port event frequency by tier, vessel age vs delay rate.

### Tier 4 — Window Functions (7 queries)
`RANK()` ports within regions, `RANK()` top 3 delay causes per port, `LAG()` quarter-over-quarter congestion trend, `LAG()` cascade delay detection, `NTILE(4)` delay quartile classification, `SUM() OVER` running total damage accumulation, `ROW_NUMBER()` worst voyage per vessel.

### Tier 5 — CTE Business Logic (5 queries)
Chronically congested port identification, cascade delay rate calculation, port event downstream impact analysis, full KPI summary view (hero query), worst arrival day by port.

---

## Key Findings

### Finding 1 — Global Delay Baseline
- **80.7%** of all 5,062 voyages experienced a delay
- Average delay (delayed voyages only): **7.64 hours**
- Worst single delay recorded: **52.6 hours** at Port of Lagos (Q3-2025)
- 977 voyages ran on time out of 5,062 total

### Finding 2 — Infrastructure Tier Gap is the Strongest Predictor of Delay
Delay severity scales with infrastructure tier in a near-doubling pattern:

| Tier | Avg Delay (hrs) | Example Ports |
|------|----------------|---------------|
| Tier 1 | 4.05 | Singapore, Rotterdam, Hamburg |
| Tier 2 | 6.31 | Mumbai, Colombo, Houston |
| Tier 3 | 12.58 | Lagos, Karachi, Chittagong |

**Root cause:** Tier 1 ports operate automated container handling, 24/7 customs pre-clearance, and redundant crane systems. Tier 3 ports run single-shift customs windows, aging single-crane infrastructure with no backup, and paper-based documentation. Each additional Tier 3 port call adds ~12.58 hours of expected delay to a voyage.

**Recommendation:** Route optimization should use infrastructure tier as the primary filter. Replacing 2 Tier 3 port calls with 2 Tier 1 alternatives saves an estimated ~17 hours per voyage — approximately $35,000 at standard vessel operating costs.

### Finding 3 — Africa Corridor is the Highest-Risk Region
- Africa average delay: **15.39 hours** — 3.3x worse than Europe (4.69 hrs)
- 8 out of 10 worst-performing routes terminate in Africa
- Port of Lagos worst single voyage: **52.6 hours** (17x Rotterdam's average)
- Singapore → Lagos identified as the world's worst shipping lane (29.43 hrs avg delay)

**Root cause:** Africa has the highest concentration of Tier 3 ports with chronic infrastructure underfunding, manual customs systems, and inadequate berth capacity for vessel volumes handled.

**Recommendation:** Africa-bound freight companies should build a minimum **15-hour delay buffer** into all schedules and mandate pre-arrival documentation submission to reduce the controllable customs component.

### Finding 4 — Port Capacity is the #1 Delay Cause Everywhere
Port capacity accounts for **34.84%** of all delay occurrences — the leading cause at **all 30 ports** without exception. Customs ranks second (26.20%) but has the highest average hours per event (5.28 hrs).

**Root cause:** Global container volumes grew 400% between 2000 and 2024 while port infrastructure expanded at roughly 150% of that pace. The system is structurally over-utilized.

**Recommendation:** Port capacity delays are outside a freight company's control. Operational focus should target the customs component (26.20%) through pre-clearance programs and the documentation component (8.21%) through digital submission — these are actionable levers.

### Finding 5 — 9 Ports are Chronically Congested (Not Situationally Bad)
Lagos and Karachi remained in the **worst delay quartile for all 8 consecutive quarters** (Jan 2024 – Dec 2025). Seven additional ports spent 5+ quarters in the worst quartile.

| Port | Quarters in Worst Quartile | Avg Delay (hrs) |
|------|--------------------------|-----------------|
| Port of Lagos | 8/8 | 14.35 |
| Port of Karachi | 8/8 | 12.00 |
| Port of Dar es Salaam | 8/8 | 11.47 |
| Port of Chittagong | 7/8 | 12.11 |
| Port of Mombasa | 7/8 | 12.29 |

**Root cause:** These ports are not having bad periods — they are operating at their infrastructure ceiling. Being in the worst quartile for 8 consecutive quarters is structural failure, not situational bad luck.

**Recommendation:** Treat these 9 ports as **permanent high-risk designations**, not quarterly reviews. Standing policy: 15-hour buffer, priority berth pre-booking 14 days in advance, mandatory pre-arrival documentation.

### Finding 6 — Cascade Delay Rate: 83.51%
When a vessel is delayed on voyage N, it is delayed again on voyage N+1 **83.51%** of the time across 3,923 consecutive voyage pairs.

**Root cause:** Counterintuitively, this 83.51% is only 2.81 percentage points above the 80.7% system-wide baseline — meaning cascade effects exist but are small. The global port system is so congested that whether or not a vessel was previously delayed barely changes its odds at the next port. Delays are **port-driven, not vessel-driven**.

**Recommendation:** Vessel-level scheduling optimization has limited return. The primary intervention should be **port selection and berth pre-booking** — the destination port will impose delays independent of the vessel's voyage history.

### Finding 7 — A Single Strike at Mombasa Generated 153.8 Hours of Vessel Delay
The highest-impact port event in the dataset: a **strike at Port of Mombasa** (April 2024) with 28.6 hours of direct downtime caused 153.8 total vessel-delay-hours across 4 affected voyages — a **5.38x delay multiplier**.

A Karachi equipment breakdown with only **6.4 hours of downtime** caused 110.9 hours of vessel delays — a **17.33x multiplier** — because Tier 3 ports have no backup equipment.

**Root cause:** When a single operational crane breaks down at a Tier 3 port, every vessel in queue absorbs the full wait. Tier 1 ports with 8-12 cranes per berth absorb equipment failures without cascading.

**Recommendation:** At $50,000/day vessel operating cost, Karachi's breakdown caused ~$231,000 in delay costs from one event. The business case for backup equipment investment at Tier 3 ports pays for itself after a handful of prevented breakdowns.

### Finding 8 — Monsoon Season Increases Asia-Pacific Delay Rate by 10.19 Percentage Points
- Non-monsoon season (Oct–May): **78.26%** delay rate, 6.60 hrs avg
- Monsoon season (Jun–Sep): **88.45%** delay rate, 7.73 hrs avg

**Recommendation:** Schedule non-critical Asia-Pacific cargo outside June–September. For monsoon-season shipments, pre-book priority berth slots and pre-clear customs documentation before vessel departure.

### Finding 9 — Vessel Age Does Not Predict Delay (Survivorship Bias)
Newest vessels (2016–2022) have **higher** average delays (9.61 hrs) than oldest vessels (2000–2005) at 8.90 hrs.

**Root cause:** Older vessels still in active service have survived because they operate well-known efficient routes with experienced crews. Poorly maintained old vessels have already been scrapped. Additionally, newer mega-vessels (24,000 TEU+) take longer to berth and process than smaller older vessels. This is **survivorship bias** in operational data.

**Recommendation:** Vessel replacement decisions should not be justified on delay reduction grounds alone. Route fit and operational experience matter more than vessel age for delay performance.

### Finding 10 — Worst Arrival Days Identified Per Port
Avoid Saturday arrivals at Dar es Salaam (22.58 hrs avg), Sunday at Lagos (20.02 hrs), Friday at Mombasa (19.57 hrs). Mumbai on Thursday has the highest single day-port delay rate in the dataset: **92.86%**.

**Root cause:** Weekend worst-days at African ports reflect reduced customs staffing — vessels arriving Saturday/Sunday face Monday morning processing queues. Mumbai's Thursday spike reflects end-of-week documentation backlog accumulation.

**Recommendation:** Day-of-week scheduling optimization costs nothing and could reduce Africa-bound delays by **3-5 hours per voyage**. For 200 annual Africa-bound voyages, that is 600-1,000 hours of delay reduction per year from scheduling alone.

---

## Project Structure

```
port-delay-intelligence/
│
├── data/
│   ├── generate_data.py          ← Domain-informed data generation script
│   ├── ports.csv                 ← 30 global ports
│   ├── vessels.csv               ← 200 vessels
│   ├── voyages.csv               ← 5,062 voyages (Jan 2024 – Dec 2025)
│   ├── delay_logs.csv            ← 7,221 delay log entries
│   ├── cargo_manifests.csv       ← 12,548 cargo manifest entries
│   └── port_events.csv           ← 182 port disruption events
│
├── sql/
│   ├── 01_validation.sql         ← Data integrity checks (3 queries)
│   ├── 02_foundational.sql       ← Baseline KPI analysis (7 queries)
│   ├── 03_intermediate.sql       ← Multi-dimensional analysis (6 queries)
│   ├── 04_window_functions.sql   ← RANK, LAG, NTILE, SUM OVER (7 queries)
│   └── 05_cte_business_logic.sql ← Hero queries — CTE chains (5 queries)
│
├── outputs/
│   ├── kpi_summary_all_ports.csv          ← All 7 KPIs for all 30 ports
│   ├── port_reliability_scores.csv        ← PRS ranked globally
│   ├── chronically_congested_ports.csv    ← 9 structurally broken ports
│   └── port_event_downstream_impact.csv   ← Event impact analysis
│
├── load_data.py                  ← Loads all CSVs into MySQL
├── schema_diagram.png            ← Entity relationship diagram
└── README.md
```

---

## How to Run

**Prerequisites:** MySQL 8.0, Python 3.12, pip packages: `faker`, `mysql-connector-python`, `pandas`

```bash
# Step 1 — Generate all 6 CSVs
python data/generate_data.py

# Step 2 — Create schema in MySQL
# Open MySQL Workbench → run sql/schema.sql

# Step 3 — Load data into MySQL
python load_data.py

# Step 4 — Run analysis
# Open each .sql file in MySQL Workbench and execute
```

---

## Data Methodology

Real port operational data is not publicly available — Maersk, DP World, and MSC do not release vessel-level delay logs. This project uses **domain-informed synthetic data** generated with realistic operational logic:

- **Tier 3 ports** assigned higher base delay hours than Tier 1 (reflecting real infrastructure gaps)
- **Monsoon season** (June–September) increases weather delay probability by 30 percentage points for Asia-Pacific routes
- **Chemical and pharmaceutical cargo** assigned higher customs delay multipliers (reflecting real inspection protocols)
- **Tankers** assigned higher delay multipliers (reflecting real inspection patterns at Middle East ports)
- **Cascade logic** baked into generation — a previously delayed vessel has 40% higher probability of delay on next voyage
- **Port events** weighted by tier — Tier 3 ports receive 3.4x more disruption events than Tier 1

This approach produces data that tells a coherent, realistic story — not random noise.

---

## Skills Demonstrated

| Skill | Evidence |
|-------|---------|
| Schema design from scratch | 6-table normalized schema with foreign keys |
| Advanced SQL | Window functions: RANK, LAG, NTILE, SUM OVER, ROW_NUMBER |
| CTE chaining | 5-CTE hero query producing full KPI dashboard |
| Business thinking | 7 KPIs defined before queries written |
| Data engineering | Domain-informed Python data generation |
| Analytical communication | 10 findings with root cause and business recommendation |
| Data visualization | Power BI dashboard — 5 visuals, interactive slicers |

---

## Author

**Samruddhi Bhandari** 

[![LinkedIn](https://img.shields.io/badge/LinkedIn-Connect-blue)](your-linkedin-url)
[![GitHub](https://img.shields.io/badge/GitHub-Portfolio-black)](your-github-url)

---

Dataset simulated using domain-informed Python scripts modeling real-world port operations — delay probabilities calibrated by infrastructure tier, cargo type, seasonal patterns, and route geography.