import random
import csv
import os
from datetime import datetime, timedelta
from faker import Faker

fake = Faker()
random.seed(42)

OUTPUT_DIR = "data"
os.makedirs(OUTPUT_DIR, exist_ok=True)

PORTS = [
    ("Port of Singapore",        "Singapore",    "Asia-Pacific",  1, 2.1),
    ("Port of Shanghai",         "China",        "Asia-Pacific",  1, 3.4),
    ("Port of Rotterdam",        "Netherlands",  "Europe",        1, 2.5),
    ("Port of Antwerp",          "Belgium",      "Europe",        1, 2.8),
    ("Port of Los Angeles",      "USA",          "Americas",      1, 3.9),
    ("Port of Hamburg",          "Germany",      "Europe",        1, 2.6),
    ("Port of Dubai (Jebel Ali)","UAE",          "Middle East",   1, 3.1),
    ("Port of Busan",            "South Korea",  "Asia-Pacific",  1, 2.3),
    ("Port of Hong Kong",        "China",        "Asia-Pacific",  1, 2.9),
    ("Port of New York",         "USA",          "Americas",      1, 4.1),
    ("Port of Mumbai",           "India",        "Asia-Pacific",  2, 6.2),
    ("Port of Colombo",          "Sri Lanka",    "Asia-Pacific",  2, 5.4),
    ("Port of Klang",            "Malaysia",     "Asia-Pacific",  2, 4.8),
    ("Port of Tanjung Pelepas",  "Malaysia",     "Asia-Pacific",  2, 4.2),
    ("Port of Felixstowe",       "UK",           "Europe",        2, 3.7),
    ("Port of Barcelona",        "Spain",        "Europe",        2, 4.3),
    ("Port of Valencia",         "Spain",        "Europe",        2, 3.9),
    ("Port of Houston",          "USA",          "Americas",      2, 5.1),
    ("Port of Santos",           "Brazil",       "Americas",      2, 7.3),
    ("Port of Khalifa",          "UAE",          "Middle East",   2, 4.6),
    ("Port of Karachi",          "Pakistan",     "Asia-Pacific",  3, 11.2),
    ("Port of Chittagong",       "Bangladesh",   "Asia-Pacific",  3, 13.5),
    ("Port of Lagos",            "Nigeria",      "Africa",        3, 14.8),
    ("Port of Mombasa",          "Kenya",        "Africa",        3, 12.1),
    ("Port of Dar es Salaam",    "Tanzania",     "Africa",        3, 13.9),
    ("Port of Beirut",           "Lebanon",      "Middle East",   3, 10.4),
    ("Port of Alexandria",       "Egypt",        "Middle East",   3, 9.8),
    ("Port of Callao",           "Peru",         "Americas",      3, 8.7),
    ("Port of Buenos Aires",     "Argentina",    "Americas",      3, 9.2),
    ("Port of Gdansk",           "Poland",       "Europe",        3, 6.1),
]

VESSEL_TYPES = ["Container Ship", "Bulk Carrier", "Tanker", "General Cargo", "Ro-Ro"]

VESSEL_DELAY_MULT = {
    "Container Ship": 1.0,
    "Bulk Carrier":   1.2,
    "Tanker":         1.4,
    "General Cargo":  1.1,
    "Ro-Ro":          0.9,
}

FLAG_COUNTRIES = [
    "Panama", "Marshall Islands", "Liberia", "Bahamas", "Malta",
    "Cyprus", "Singapore", "Greece", "China", "Norway"
]

CARGO_TYPES = [
    ("Electronics",     1.3),
    ("Chemicals",       2.1),
    ("Pharmaceuticals", 1.9),
    ("Perishables",     1.1),
    ("Bulk Grain",      0.8),
    ("Machinery",       1.2),
    ("Textiles",        0.9),
    ("Automobiles",     1.0),
    ("Steel/Metal",     1.1),
    ("Consumer Goods",  1.0),
]

EVENT_TYPES = ["storm", "strike", "government_inspection", "equipment_breakdown", "cyber_incident"]

def random_date(start, end):
    delta = end - start
    return start + timedelta(days=random.randint(0, delta.days))

def is_monsoon(dt, region):
    if region == "Asia-Pacific" and dt.month in [6, 7, 8, 9]:
        return True
    return False

def get_quarter(dt):
    return f"Q{((dt.month - 1) // 3) + 1}-{dt.year}"

def calculate_delay(port_base, vessel_mult, cargo_customs_mult,
                    is_monsoon_flag, prev_voyage_delayed):
    base = port_base * vessel_mult
    delay_hours = 0
    delay_logs = []

    weather_prob = 0.55 if is_monsoon_flag else 0.25
    if random.random() < weather_prob:
        hours = round(random.uniform(1, base * 1.5), 1)
        delay_logs.append(("weather", hours))
        delay_hours += hours

    customs_prob = 0.30 * cargo_customs_mult
    if random.random() < min(customs_prob, 0.85):
        hours = round(random.uniform(1, base * cargo_customs_mult), 1)
        delay_logs.append(("customs", hours))
        delay_hours += hours

    if random.random() < 0.15:
        hours = round(random.uniform(1, base * 0.8), 1)
        delay_logs.append(("equipment_failure", hours))
        delay_hours += hours

    if random.random() < 0.20:
        hours = round(random.uniform(1, base * 1.2), 1)
        delay_logs.append(("port_capacity", hours))
        delay_hours += hours

    if random.random() < 0.12:
        hours = round(random.uniform(0.5, base * 0.5), 1)
        delay_logs.append(("documentation", hours))
        delay_hours += hours

    if prev_voyage_delayed and random.random() < 0.40:
        hours = round(random.uniform(1, base * 0.7), 1)
        delay_logs.append(("port_capacity", hours))
        delay_hours += hours

    return round(delay_hours, 1), delay_logs

# GENERATE PORTS
print("Generating ports...")
ports_rows = []
for i, (name, country, region, tier, base_delay) in enumerate(PORTS, start=1):
    capacity = {1: random.randint(15000, 25000),
                2: random.randint(5000, 14999),
                3: random.randint(500, 4999)}[tier]
    ports_rows.append({
        "port_id": i, "port_name": name, "country": country,
        "region": region, "infrastructure_tier": tier,
        "capacity_TEU": capacity, "base_delay_hours": base_delay
    })

with open(f"{OUTPUT_DIR}/ports.csv", "w", newline="") as f:
    writer = csv.DictWriter(f, fieldnames=ports_rows[0].keys())
    writer.writeheader(); writer.writerows(ports_rows)
print(f"  ✓ {len(ports_rows)} ports")

# GENERATE VESSELS
print("Generating vessels...")
vessel_prefixes = ["MV", "MS", "SS", "MT", "CMA", "MSC", "EVER", "COSCO", "ONE", "NYK"]
vessel_names_used = set()
vessels_rows = []

for i in range(1, 201):
    vtype = random.choice(VESSEL_TYPES)
    capacity = {
        "Container Ship": random.randint(5000, 24000),
        "Bulk Carrier":   random.randint(30000, 180000),
        "Tanker":         random.randint(50000, 300000),
        "General Cargo":  random.randint(2000, 15000),
        "Ro-Ro":          random.randint(1000, 8000),
    }[vtype]
    while True:
        name = f"{random.choice(vessel_prefixes)} {fake.last_name()} {random.randint(1, 99)}"
        if name not in vessel_names_used:
            vessel_names_used.add(name)
            break
    vessels_rows.append({
        "vessel_id": i, "vessel_name": name, "vessel_type": vtype,
        "capacity_TEU": capacity, "flag_country": random.choice(FLAG_COUNTRIES),
        "build_year": random.randint(2000, 2022)
    })

with open(f"{OUTPUT_DIR}/vessels.csv", "w", newline="") as f:
    writer = csv.DictWriter(f, fieldnames=vessels_rows[0].keys())
    writer.writeheader(); writer.writerows(vessels_rows)
print(f"  ✓ {len(vessels_rows)} vessels")

# GENERATE VOYAGES + DELAY LOGS
print("Generating voyages and delay logs...")

START_DATE = datetime(2024, 1, 1)
END_DATE   = datetime(2025, 12, 31)

voyages_rows = []
delay_logs_rows = []
voyage_id = 1
delay_id  = 1
vessel_last_delayed = {}
port_lookup = {p["port_id"]: p for p in ports_rows}

for vessel in vessels_rows:
    vid   = vessel["vessel_id"]
    vtype = vessel["vessel_type"]
    vmult = VESSEL_DELAY_MULT[vtype]
    num_voyages  = random.randint(20, 30)
    current_date = START_DATE + timedelta(days=random.randint(0, 30))

    for _ in range(num_voyages):
        if current_date > END_DATE:
            break

        origin_id = random.randint(1, 30)
        dest_id   = random.randint(1, 30)
        while dest_id == origin_id:
            dest_id = random.randint(1, 30)

        dest_port  = port_lookup[dest_id]
        base_delay = dest_port["base_delay_hours"]
        region     = dest_port["region"]

        voyage_days       = random.randint(5, 30)
        scheduled_arrival = current_date + timedelta(days=voyage_days)

        # hard stop — no voyages past Dec 2025
        if scheduled_arrival > END_DATE:
            break

        monsoon_flag = is_monsoon(scheduled_arrival, region)
        prev_delayed = vessel_last_delayed.get(vid, False)
        cargo_name, cargo_mult = random.choice(CARGO_TYPES)

        total_delay, delay_breakdown = calculate_delay(
            base_delay, vmult, cargo_mult, monsoon_flag, prev_delayed
        )

        actual_arrival = scheduled_arrival + timedelta(hours=total_delay)
        is_delayed     = total_delay > 0

        voyages_rows.append({
            "voyage_id":           voyage_id,
            "vessel_id":           vid,
            "origin_port_id":      origin_id,
            "destination_port_id": dest_id,
            "scheduled_arrival":   scheduled_arrival.strftime("%Y-%m-%d %H:%M:%S"),
            "actual_arrival":      actual_arrival.strftime("%Y-%m-%d %H:%M:%S"),
            "total_delay_hours":   total_delay,
            "is_delayed":          1 if is_delayed else 0,
            "quarter":             get_quarter(scheduled_arrival)
        })

        for (cat, hrs) in delay_breakdown:
            delay_logs_rows.append({
                "delay_id":       delay_id,
                "voyage_id":      voyage_id,
                "delay_category": cat,
                "delay_hours":    hrs,
                "recorded_date":  scheduled_arrival.strftime("%Y-%m-%d")
            })
            delay_id += 1

        vessel_last_delayed[vid] = is_delayed
        voyage_id    += 1
        current_date  = scheduled_arrival + timedelta(days=random.randint(2, 10))

with open(f"{OUTPUT_DIR}/voyages.csv", "w", newline="") as f:
    writer = csv.DictWriter(f, fieldnames=voyages_rows[0].keys())
    writer.writeheader(); writer.writerows(voyages_rows)

with open(f"{OUTPUT_DIR}/delay_logs.csv", "w", newline="") as f:
    writer = csv.DictWriter(f, fieldnames=delay_logs_rows[0].keys())
    writer.writeheader(); writer.writerows(delay_logs_rows)

print(f"  ✓ {len(voyages_rows)} voyages")
print(f"  ✓ {len(delay_logs_rows)} delay log entries")

# GENERATE CARGO MANIFESTS
print("Generating cargo manifests...")
manifests_rows = []
manifest_id = 1

for voyage in voyages_rows:
    num_cargo      = random.randint(1, 4)
    selected_cargo = random.sample(CARGO_TYPES, num_cargo)
    for (cargo_name, _) in selected_cargo:
        quantity = random.randint(50, 2000)
        value    = round(quantity * random.uniform(500, 50000), 2)
        manifests_rows.append({
            "manifest_id":        manifest_id,
            "voyage_id":          voyage["voyage_id"],
            "cargo_type":         cargo_name,
            "quantity_TEU":       quantity,
            "declared_value_USD": value
        })
        manifest_id += 1

with open(f"{OUTPUT_DIR}/cargo_manifests.csv", "w", newline="") as f:
    writer = csv.DictWriter(f, fieldnames=manifests_rows[0].keys())
    writer.writeheader(); writer.writerows(manifests_rows)
print(f"  ✓ {len(manifests_rows)} cargo manifest entries")

# GENERATE PORT EVENTS
print("Generating port events...")
events_rows = []
event_id = 1

for port in ports_rows:
    pid    = port["port_id"]
    tier   = port["infrastructure_tier"]
    region = port["region"]
    num_events = {1: random.randint(2, 5),
                  2: random.randint(4, 8),
                  3: random.randint(6, 14)}[tier]

    for _ in range(num_events):
        event_date = random_date(START_DATE, END_DATE)
        event_type = random.choice(EVENT_TYPES)
        if region == "Asia-Pacific" and event_date.month in [6, 7, 8, 9]:
            event_type = random.choice(["storm", "storm", "strike",
                                        "government_inspection", "equipment_breakdown"])
        impact = {
            "storm":                 round(random.uniform(12, 72), 1),
            "strike":                round(random.uniform(24, 96), 1),
            "government_inspection": round(random.uniform(6,  36), 1),
            "equipment_breakdown":   round(random.uniform(4,  24), 1),
            "cyber_incident":        round(random.uniform(8,  48), 1),
        }[event_type]

        events_rows.append({
            "event_id":     event_id,
            "port_id":      pid,
            "event_date":   event_date.strftime("%Y-%m-%d"),
            "event_type":   event_type,
            "impact_hours": impact,
            "description":  f"{event_type.replace('_', ' ').title()} at {port['port_name']}"
        })
        event_id += 1

with open(f"{OUTPUT_DIR}/port_events.csv", "w", newline="") as f:
    writer = csv.DictWriter(f, fieldnames=events_rows[0].keys())
    writer.writeheader(); writer.writerows(events_rows)
print(f"  ✓ {len(events_rows)} port events")

# SUMMARY
print("\n All CSVs generated in /data folder:")
print(f"   ports.csv           → {len(ports_rows)} rows")
print(f"   vessels.csv         → {len(vessels_rows)} rows")
print(f"   voyages.csv         → {len(voyages_rows)} rows")
print(f"   delay_logs.csv      → {len(delay_logs_rows)} rows")
print(f"   cargo_manifests.csv → {len(manifests_rows)} rows")
print(f"   port_events.csv     → {len(events_rows)} rows")
total = (len(ports_rows) + len(vessels_rows) + len(voyages_rows) +
         len(delay_logs_rows) + len(manifests_rows) + len(events_rows))
print(f"\n   TOTAL ROWS: {total}") 