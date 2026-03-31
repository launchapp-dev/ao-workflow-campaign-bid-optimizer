#!/usr/bin/env bash
# compile-report.sh — Assembles all phase outputs into a structured optimization report
# Outputs: output/optimization-report.md

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

OUTPUT_DIR="$PROJECT_ROOT/output"
TEMPLATES_DIR="$PROJECT_ROOT/templates"
REPORT="$OUTPUT_DIR/optimization-report.md"

echo "=== Campaign Bid Optimizer: Report Compilation ==="

# Check all required inputs exist
REQUIRED_FILES=(
  "$OUTPUT_DIR/metrics-report.yaml"
  "$OUTPUT_DIR/segment-classifications.yaml"
  "$OUTPUT_DIR/bid-adjustments.yaml"
)

for f in "${REQUIRED_FILES[@]}"; do
  if [ ! -f "$f" ]; then
    echo "ERROR: Required file missing: $f"
    echo "Run the full pipeline first (ao workflow run optimize)"
    exit 1
  fi
done

# Use python3 to parse YAML outputs and assemble the markdown report
PROJECT_ROOT_FOR_PYTHON="$PROJECT_ROOT"
python3 - "$PROJECT_ROOT_FOR_PYTHON" <<'PYTHON'
import json
import os
import datetime
import sys

project_root = sys.argv[1]
output_dir = os.path.join(project_root, "output")

# Read available YAML files as plain text (simple key: value parsing)
def read_file_safe(path):
    try:
        with open(path) as f:
            return f.read()
    except FileNotFoundError:
        return "(file not found)"

now = datetime.datetime.now().strftime("%Y-%m-%d %H:%M UTC")
report_path = os.path.join(output_dir, "optimization-report.md")

metrics_content = read_file_safe(os.path.join(output_dir, "metrics-report.yaml"))
segments_content = read_file_safe(os.path.join(output_dir, "segment-classifications.yaml"))
bids_content = read_file_safe(os.path.join(output_dir, "bid-adjustments.yaml"))
budget_content = read_file_safe(os.path.join(output_dir, "budget-allocation.yaml"))
validation_content = read_file_safe(os.path.join(output_dir, "data-validation.json"))

report = f"""# Campaign Bid Optimization Report
Generated: {now}

---

## Data Validation Summary

```json
{validation_content}
```

---

## Performance Metrics

```yaml
{metrics_content}
```

---

## Segment Classifications

```yaml
{segments_content}
```

---

## Bid Adjustment Recommendations

```yaml
{bids_content}
```

---

## Budget Reallocation Plan

```yaml
{budget_content}
```

---

*This report was compiled automatically by the Campaign Bid Optimizer pipeline.*
*Review output/executive-summary.md for the human-readable summary.*
"""

with open(report_path, "w") as f:
    f.write(report)

print(f"Report written to: {report_path}")
print(f"Report size: {len(report)} characters")
PYTHON

echo ""
echo "Optimization report: $REPORT"
echo "=== Report compilation complete ==="
