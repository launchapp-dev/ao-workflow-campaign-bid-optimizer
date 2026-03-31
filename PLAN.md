# Campaign Bid Optimizer — Example Plan

## Overview

A programmatic advertising optimization pipeline that ingests campaign performance data, calculates key metrics (ROAS, CPA, CTR, CVR), segments campaigns by performance tiers, recommends bid adjustments per segment, reallocates budget across campaigns, and generates optimization reports. Demonstrates AO as a **data-driven advertising operations system** — agents analyze real performance data, apply statistical thresholds, and produce actionable bid/budget recommendations on a recurring schedule.

**Key distinction from ad-campaign:** This is about **optimizing existing running campaigns**, not creating new ones. It's the feedback loop — ingest metrics, analyze, adjust, report.

---

## Agents

| Agent | Model | Role |
|---|---|---|
| **data-processor** | `claude-haiku-4-5` | Ingests raw performance CSVs, normalizes data, validates completeness |
| **metric-calculator** | `claude-sonnet-4-6` | Computes derived metrics (ROAS, CPA, CVR, quality scores), detects anomalies |
| **segment-analyst** | `claude-opus-4-6` | Classifies campaigns into performance tiers, identifies root causes of over/underperformance |
| **bid-optimizer** | `claude-sonnet-4-6` | Generates specific bid adjustment recommendations per segment with confidence levels |
| **budget-allocator** | `claude-sonnet-4-6` | Reallocates budget across campaigns based on segment analysis and optimization goals |
| **report-generator** | `claude-haiku-4-5` | Compiles optimization report with scorecards, before/after projections, executive summary |

**Models used:** 3 different models — Haiku for data processing and report compilation (fast, cheap), Sonnet for analytical optimization work, Opus for the highest-judgment task (segment analysis and root cause diagnosis).

---

## Phase Pipeline

```
1. ingest-data          (command)  — Validate and normalize raw CSV performance data with jq/csvtool
2. calculate-metrics    (agent)    — Compute ROAS, CPA, CTR, CVR, quality scores; flag anomalies
3. segment-analysis     (agent)    — Classify campaigns into tiers; diagnose over/underperformance
4. segment-review       (agent)    — Review segment classifications for accuracy
                                     Decision: advance | rework
   on_verdict:
     rework → segment-analysis (max 2 attempts)
5. optimize-bids        (agent)    — Generate bid adjustment recommendations per segment
6. allocate-budget      (agent)    — Reallocate budget across campaigns based on segment performance
7. budget-review        (agent)    — Review budget reallocation for risk and constraint compliance
                                     Decision: advance | rework
   on_verdict:
     rework → allocate-budget (max 2 attempts)
8. generate-report      (command)  — Compile all outputs into structured optimization report
9. executive-summary    (agent)    — Write human-readable executive summary with key actions
```

### Key Routing

- **Segment review loop** — segment-analyst's classifications are reviewed before bid optimization begins; prevents cascading errors from bad segmentation
- **Budget review loop** — budget reallocation is reviewed for risk constraints (no single campaign gets >X% of total budget, minimum spend floors)
- **Two command phases** — data ingestion (deterministic CSV processing) and report compilation (assembles structured outputs)
- **Memory MCP** — tracks historical performance trends and past optimization decisions for context

---

## Workflows

### `optimize` (default)
Full pipeline: ingest → metrics → segment → review → bids → budget → review → report → summary

### `quick-analysis`
Analysis only: ingest → metrics → segment → review (useful for understanding campaign health without making changes)

### `bid-only`
Skip budget reallocation: ingest → metrics → segment → review → bids → report → summary (when budget is fixed)

---

## Schedule

```yaml
hourly-metrics:
  cron: "0 * * * *"              # Every hour — refresh metrics
  workflow_ref: quick-analysis
  description: "Hourly campaign health check"

daily-optimize:
  cron: "0 6 * * *"             # Daily at 6 AM — full optimization
  workflow_ref: optimize
  description: "Daily bid optimization cycle"

weekly-report:
  cron: "0 9 * * 1"             # Monday 9 AM — weekly trend report
  workflow_ref: optimize
  description: "Weekly optimization report with trend analysis"
```

---

## MCP Servers

| Server | Package | Purpose |
|---|---|---|
| **filesystem** | `@modelcontextprotocol/server-filesystem` | Read/write all data files, reports, and configs |
| **memory** | `@modelcontextprotocol/server-memory` | Track historical performance trends, past optimization decisions, segment evolution |
| **sequential-thinking** | `@modelcontextprotocol/server-sequential-thinking` | Structured reasoning for segment analysis and budget allocation decisions |

---

## Supporting Files

```
examples/campaign-bid-optimizer/
├── .ao/workflows/
│   ├── agents.yaml
│   ├── phases.yaml
│   ├── workflows.yaml
│   ├── schedules.yaml
│   └── mcp-servers.yaml
├── config/
│   ├── optimization-rules.yaml      # Bid adjustment thresholds, constraints, guardrails
│   ├── segment-definitions.yaml     # Performance tier definitions (star, growth, watch, pause)
│   └── budget-constraints.yaml      # Min/max allocations, daily caps, ramp-up limits
├── templates/
│   ├── optimization-report.md       # Template for the output report
│   ├── segment-scorecard.md         # Template for per-segment scorecards
│   └── executive-summary.md         # Template for exec summary
├── sample-data/
│   ├── campaign-performance.csv     # Raw performance data (impressions, clicks, conversions, spend, revenue)
│   ├── segment-history.csv          # Historical segment classifications
│   └── bid-history.csv              # Previous bid adjustments and outcomes
├── output/                          # All generated outputs
│   ├── normalized-data.json         # From ingest-data
│   ├── metrics-report.yaml          # From calculate-metrics
│   ├── segment-classifications.yaml # From segment-analysis
│   ├── bid-adjustments.yaml         # From optimize-bids
│   ├── budget-allocation.yaml       # From allocate-budget
│   ├── optimization-report.md       # From generate-report
│   └── executive-summary.md         # From executive-summary
├── scripts/
│   ├── ingest-data.sh               # Validates and normalizes CSV data using jq/csvtool
│   └── compile-report.sh            # Assembles outputs into final report
├── PLAN.md
├── CLAUDE.md
└── README.md
```

---

## Phase Details

### 1. ingest-data (command)
- **Program:** `bash scripts/ingest-data.sh`
- **Action:** Read `sample-data/campaign-performance.csv`, validate column completeness, normalize field names, convert to JSON for downstream agents. Flag rows with missing required fields.
- **Output:** `output/normalized-data.json`
- **Timeout:** 60 seconds

### 2. calculate-metrics (agent: metric-calculator)
- **Input:** `output/normalized-data.json`, `config/optimization-rules.yaml`
- **Action:** For each campaign, compute: ROAS (revenue/spend), CPA (spend/conversions), CTR (clicks/impressions), CVR (conversions/clicks), quality score (composite). Flag anomalies (>2σ deviation from trailing average, sudden drops/spikes).
- **Output:** `output/metrics-report.yaml` — per-campaign metrics with anomaly flags

### 3. segment-analysis (agent: segment-analyst)
- **Input:** `output/metrics-report.yaml`, `config/segment-definitions.yaml`, memory (historical trends)
- **Action:** Classify each campaign into performance tiers: **star** (high ROAS, scale up), **growth** (positive trend, nurture), **watch** (declining metrics, investigate), **pause** (below thresholds, reduce spend). For each classification, provide root cause analysis.
- **Output:** `output/segment-classifications.yaml` — per-campaign tier, confidence, reasoning

### 4. segment-review (agent: segment-analyst) — DECISION CONTRACT
- **Input:** `output/segment-classifications.yaml`, `output/metrics-report.yaml`
- **Action:** Self-review segment classifications for consistency — check that tier assignments match the metric thresholds in `config/segment-definitions.yaml`, verify no campaigns were missed, ensure confidence levels are calibrated.
- **Verdict:** `advance` (classifications look correct) or `rework` (inconsistencies found, re-do analysis)
- **Decision contract:** `{ verdict: "advance" | "rework", reasoning: string }`
- **Max 2 rework attempts**

### 5. optimize-bids (agent: bid-optimizer)
- **Input:** `output/segment-classifications.yaml`, `output/metrics-report.yaml`, `config/optimization-rules.yaml`, memory (past bid adjustments)
- **Action:** For each campaign, based on its segment tier:
  - **star:** Increase bid by 10-25% (scale winners)
  - **growth:** Increase bid by 5-10% (nurture momentum)
  - **watch:** Decrease bid by 10-20% (protect spend)
  - **pause:** Decrease bid by 50%+ or pause (stop bleeding)
  Include confidence level and projected impact for each recommendation.
- **Output:** `output/bid-adjustments.yaml` — per-campaign bid changes with projections

### 6. allocate-budget (agent: budget-allocator)
- **Input:** `output/bid-adjustments.yaml`, `output/segment-classifications.yaml`, `config/budget-constraints.yaml`
- **Action:** Reallocate total budget across campaigns. Shift spend from pause/watch campaigns to star/growth. Respect constraints: no single campaign >30% of total, minimum spend floors, daily ramp-up limits. Calculate projected portfolio-level impact.
- **Output:** `output/budget-allocation.yaml` — per-campaign budget, deltas, projected metrics

### 7. budget-review (agent: bid-optimizer) — DECISION CONTRACT
- **Input:** `output/budget-allocation.yaml`, `config/budget-constraints.yaml`
- **Action:** Verify budget reallocation respects all constraints. Check that total budget is conserved, no campaign exceeds caps, ramp-up limits are honored, projected ROAS at portfolio level is acceptable.
- **Verdict:** `advance` (allocation is sound) or `rework` (constraint violations or risky allocation)
- **Decision contract:** `{ verdict: "advance" | "rework", reasoning: string }`
- **Max 2 rework attempts**

### 8. generate-report (command)
- **Program:** `bash scripts/compile-report.sh`
- **Action:** Assemble all YAML outputs into a structured markdown optimization report using `templates/optimization-report.md`. Include per-segment scorecards from `templates/segment-scorecard.md`.
- **Output:** `output/optimization-report.md`
- **Timeout:** 60 seconds

### 9. executive-summary (agent: report-generator)
- **Input:** `output/optimization-report.md`, memory (historical context)
- **Action:** Write a concise executive summary: portfolio health (how many campaigns in each tier), top 3 actions to take, projected impact of recommendations, week-over-week trend comparison. Save historical context to memory for future runs.
- **Output:** `output/executive-summary.md`

---

## AO Features Demonstrated

1. **Scheduled workflows** — Hourly quick analysis, daily full optimization, weekly reports (3 different schedules)
2. **Multi-agent pipeline** — 6 agents with distinct roles across the optimization lifecycle
3. **Command phases** — Data ingestion (CSV processing with jq) and report compilation (shell script assembly)
4. **Decision contracts** — Segment review and budget review use structured advance/rework verdicts
5. **Output contracts** — Structured YAML outputs for metrics, segments, bids, and budget allocations
6. **Phase routing / rework loops** — Two review gates with rework routing (segment + budget)
7. **Memory MCP** — Tracks historical performance, past decisions, and segment evolution across runs
8. **Multi-model routing** — Haiku for I/O work, Sonnet for optimization, Opus for judgment calls
9. **Multiple workflows** — Full optimize, quick analysis, and bid-only modes

---

## Design Decisions

- **No ad platform APIs** — This pipeline reads from CSV files (which could be exports from Google Ads, Meta, etc.) and outputs recommendations as files. The README explains where you'd plug in real platform APIs for automated bid execution.
- **Memory for historical context** — Unlike ad-campaign which is a one-shot pipeline, bid optimization is iterative. Memory MCP tracks past decisions so the optimizer can learn what worked and what didn't.
- **Two review gates** — Segment classification and budget allocation are the two highest-risk decisions. Incorrect segmentation cascades to bad bid recommendations. Incorrect budget allocation can waste significant spend. Both get explicit review phases.
- **Opus only for segmentation** — Root cause analysis of why campaigns are over/underperforming is the highest-judgment task. Metric calculation and bid optimization follow rules more mechanically.
- **Separate from ad-campaign** — ad-campaign creates new campaigns. This optimizes existing ones. They're complementary — ad-campaign is the creation pipeline, bid-optimizer is the ongoing optimization loop.
- **CSV-based input** — Real ad platforms export performance data as CSV. Using CSV input makes this immediately usable with real data exports.

---

## README Outline

1. One-liner: "AI-powered campaign bid optimization — from performance data to actionable bid and budget recommendations"
2. Workflow diagram (ASCII showing phase flow with two review loops)
3. Quick start: `cd examples/campaign-bid-optimizer && ao daemon start`
4. Agent roster table
5. How the optimization loop works (segment → bid → budget → review)
6. Performance tier definitions (star, growth, watch, pause)
7. Sample output walkthrough
8. Configuration (optimization rules, segment thresholds, budget constraints)
9. Scheduling (hourly health checks, daily optimization, weekly reports)
10. AO features demonstrated
11. Extending with real ad platforms (Google Ads API, Meta Marketing API)
12. Requirements (no API keys needed — runs on CSV data)
