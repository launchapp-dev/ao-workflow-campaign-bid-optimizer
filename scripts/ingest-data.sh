#!/usr/bin/env bash
# ingest-data.sh — Validate and normalize campaign performance CSV data
# Outputs: output/normalized-data.json, output/data-validation.json

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

INPUT_CSV="$PROJECT_ROOT/sample-data/campaign-performance.csv"
OUTPUT_JSON="$PROJECT_ROOT/output/normalized-data.json"
VALIDATION_JSON="$PROJECT_ROOT/output/data-validation.json"

mkdir -p "$PROJECT_ROOT/output"

echo "=== Campaign Bid Optimizer: Data Ingestion ==="
echo "Input: $INPUT_CSV"

# Verify input file exists
if [ ! -f "$INPUT_CSV" ]; then
  echo "ERROR: Input file not found: $INPUT_CSV"
  exit 1
fi

# Count rows and check header
TOTAL_ROWS=$(tail -n +2 "$INPUT_CSV" | wc -l | tr -d ' ')
HEADER=$(head -1 "$INPUT_CSV")

REQUIRED_COLS="campaign_id,campaign_name,date,impressions,clicks,conversions,spend,revenue,current_bid"
echo "Header: $HEADER"
echo "Total data rows: $TOTAL_ROWS"

# Validate all required columns are present
for col in campaign_id campaign_name date impressions clicks conversions spend revenue current_bid; do
  if ! echo "$HEADER" | grep -q "$col"; then
    echo "ERROR: Missing required column: $col"
    exit 1
  fi
done

echo "All required columns present."

# Convert CSV to JSON using python3 (built-in csv module)
PROJECT_ROOT_FOR_PYTHON="$PROJECT_ROOT"
python3 - "$PROJECT_ROOT_FOR_PYTHON" <<'PYTHON'
import csv
import json
import sys
import os

project_root = sys.argv[1]
input_csv = os.path.join(project_root, "sample-data", "campaign-performance.csv")
output_json = os.path.join(project_root, "output", "normalized-data.json")
validation_json = os.path.join(project_root, "output", "data-validation.json")

campaigns = {}
flagged_rows = []
all_rows = []
dates = []

with open(input_csv) as f:
    reader = csv.DictReader(f)
    for i, row in enumerate(reader, 1):
        normalized = {
            "campaign_id": row["campaign_id"].strip(),
            "campaign_name": row["campaign_name"].strip(),
            "date": row["date"].strip(),
            "impressions": int(row["impressions"]),
            "clicks": int(row["clicks"]),
            "conversions": int(row["conversions"]),
            "spend": float(row["spend"]),
            "revenue": float(row["revenue"]),
            "current_bid": float(row["current_bid"])
        }

        # Validation checks
        flags = []
        if normalized["impressions"] < 0:
            flags.append("negative impressions")
        if normalized["clicks"] < 0:
            flags.append("negative clicks")
        if normalized["spend"] < 0:
            flags.append("negative spend")
        if normalized["spend"] == 0 and normalized["conversions"] > 0:
            flags.append("conversions with zero spend")
        if normalized["clicks"] > normalized["impressions"]:
            flags.append("clicks exceed impressions")

        if flags:
            flagged_rows.append({"row": i, "campaign_id": normalized["campaign_id"], "flags": flags})

        all_rows.append(normalized)
        dates.append(normalized["date"])

        if normalized["campaign_id"] not in campaigns:
            campaigns[normalized["campaign_id"]] = normalized["campaign_name"]

completeness_pct = round((len(all_rows) - len(flagged_rows)) / len(all_rows) * 100, 2) if all_rows else 0

with open(output_json, "w") as f:
    json.dump({"campaigns": all_rows}, f, indent=2)

validation = {
    "total_campaigns": len(campaigns),
    "total_rows": len(all_rows),
    "completeness_pct": completeness_pct,
    "flagged_rows": flagged_rows,
    "date_range": {"start": min(dates), "end": max(dates)},
    "campaigns": [{"id": k, "name": v} for k, v in campaigns.items()]
}

with open(validation_json, "w") as f:
    json.dump(validation, f, indent=2)

print(f"Normalized {len(all_rows)} rows across {len(campaigns)} campaigns")
print(f"Date range: {min(dates)} to {max(dates)}")
print(f"Completeness: {completeness_pct}%")
if flagged_rows:
    print(f"WARNING: {len(flagged_rows)} rows flagged — see {validation_json}")
else:
    print("No data quality issues found.")
PYTHON

echo ""
echo "Output written to: $OUTPUT_JSON"
echo "Validation report: $VALIDATION_JSON"
echo "=== Ingestion complete ==="
