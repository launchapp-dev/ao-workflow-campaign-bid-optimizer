# Campaign Bid Optimizer — Agent Context

## What This Project Does

This is a programmatic advertising bid optimization pipeline. It ingests campaign performance
CSV exports (as you'd get from Google Ads, Meta Ads Manager, or any DSP), calculates key
performance metrics, classifies campaigns into performance tiers, then generates specific bid
adjustment and budget reallocation recommendations.

**This optimizes existing running campaigns.** It is NOT a campaign creation tool.

## Directory Layout

```
campaign-bid-optimizer/
├── .ao/workflows/        # AO workflow definitions
├── config/               # Thresholds, rules, constraints (READ THESE FIRST)
│   ├── optimization-rules.yaml   # Bid adjustment rules, benchmarks, anomaly thresholds
│   ├── segment-definitions.yaml  # Star/Growth/Watch/Pause tier criteria
│   └── budget-constraints.yaml   # Hard limits: caps, floors, ramp limits
├── sample-data/          # Input CSV files
│   ├── campaign-performance.csv  # Raw performance data (3 days of 10 campaigns)
│   ├── bid-history.csv           # Previous bid adjustments and outcomes
│   └── segment-history.csv       # Previous segment classifications
├── scripts/              # Command phase scripts
│   ├── ingest-data.sh            # Normalizes CSV → JSON
│   └── compile-report.sh         # Assembles outputs → optimization-report.md
├── templates/            # Report structure guides (not data — structural templates)
├── output/               # All generated outputs (written by agents and scripts)
└── CLAUDE.md
```

## Data Flow

```
sample-data/campaign-performance.csv
  → [ingest-data.sh]
  → output/normalized-data.json
  → [metric-calculator agent]
  → output/metrics-report.yaml
  → [segment-analyst agent]
  → output/segment-classifications.yaml
  → [bid-optimizer agent]
  → output/bid-adjustments.yaml
  → [budget-allocator agent]
  → output/budget-allocation.yaml
  → [compile-report.sh]
  → output/optimization-report.md
  → [report-generator agent]
  → output/executive-summary.md
```

## Key Conventions

- All output files go to `output/` — never write to `sample-data/` or `config/`
- Config files define the rules — agents must follow them, not invent new thresholds
- Memory MCP tracks historical runs — use it to compare trends and avoid repeating failed adjustments
- The segment-review and budget-review phases are self-review gates — the same agent that produced
  the output reviews it for consistency against the config thresholds

## Performance Tier Definitions (Quick Reference)

| Tier | ROAS | CPA | Action |
|------|------|-----|--------|
| Star | >= 3.0 | <= target | Increase bids 15-25%, increase budget 20-40% |
| Growth | 2.0-3.0 | improving | Increase bids 5-10%, increase budget 10-20% |
| Watch | 1.5-2.0 | mixed | Decrease bids 10-20%, decrease budget 20-30% |
| Pause | < 1.5 | > 2x target | Decrease bids 50-80%, reallocate budget |

## Sample Data Context

The included `campaign-performance.csv` has 10 campaigns over 3 days:
- CAM001: Brand Awareness — ROAS ~3.7 (star candidate)
- CAM002: Retargeting — ROAS ~3.85 (strong star)
- CAM003: Prospecting — ROAS ~0.9 (pause — spending 10% more than earning)
- CAM004: Competitor Keywords — ROAS ~0.79 (pause — persistent poor performance)
- CAM005: Email List High Value — ROAS ~6.68 (clear star)
- CAM006: Mobile App — ROAS ~0.67 (pause — below 1.0)
- CAM007: YouTube Pre-Roll — ROAS ~0.53 (pause — worst performer)
- CAM008: Shopping Best Sellers — ROAS ~4.49 (star)
- CAM009: Display Awareness — ROAS ~0.39 (pause — brand awareness with poor conversion)
- CAM010: Search Branded — ROAS ~6.99 (clear star)

## No API Keys Required

This pipeline reads CSV files and writes Markdown/YAML reports. No ad platform API access needed.
To apply recommendations to a live ad account, export from your platform → run the pipeline → apply the output recommendations manually or via the platform's bulk upload feature.
