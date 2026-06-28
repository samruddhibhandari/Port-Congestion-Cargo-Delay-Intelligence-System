import mysql.connector
import csv
import os


conn = mysql.connector.connect(
    host="localhost",
    user="root",
    password="MYSQL_PASSWORD",
    database="port_intelligence"
)
cursor = conn.cursor()
print(" Connected to MySQL\n")

DATA_DIR = "data"

# HELPER

def load_csv(filename, table, columns, transform=None):
    filepath = os.path.join(DATA_DIR, filename)
    with open(filepath, newline="", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        rows = list(reader)

    if transform:
        rows = [transform(r) for r in rows]

    placeholders = ", ".join(["%s"] * len(columns))
    col_names    = ", ".join(columns)
    sql = f"INSERT INTO {table} ({col_names}) VALUES ({placeholders})"

    data = [tuple(row[col] for col in columns) for row in rows]
    cursor.executemany(sql, data)
    conn.commit()
    print(f"  ✓ {table}: {len(data)} rows loaded")


print("Loading tables...")

# 1. ports
load_csv("ports.csv", "ports",
    ["port_id", "port_name", "country", "region",
     "infrastructure_tier", "capacity_TEU", "base_delay_hours"])

# 2. vessels
load_csv("vessels.csv", "vessels",
    ["vessel_id", "vessel_name", "vessel_type",
     "capacity_TEU", "flag_country", "build_year"])

# 3. voyages
load_csv("voyages.csv", "voyages",
    ["voyage_id", "vessel_id", "origin_port_id", "destination_port_id",
     "scheduled_arrival", "actual_arrival", "total_delay_hours",
     "is_delayed", "quarter"])

# 4. delay_logs
load_csv("delay_logs.csv", "delay_logs",
    ["delay_id", "voyage_id", "delay_category",
     "delay_hours", "recorded_date"])

# 5. cargo_manifests
load_csv("cargo_manifests.csv", "cargo_manifests",
    ["manifest_id", "voyage_id", "cargo_type",
     "quantity_TEU", "declared_value_USD"])

# 6. port_events
load_csv("port_events.csv", "port_events",
    ["event_id", "port_id", "event_date",
     "event_type", "impact_hours", "description"])

print("\n All tables loaded successfully")
print("   Open MySQL Workbench and run:")
print("   SELECT COUNT(*) FROM voyages;")

cursor.close()
conn.close()