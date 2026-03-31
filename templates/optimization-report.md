# Campaign Bid Optimization Report
Generated: {{DATE}}

---

## Data Validation Summary

- Total campaigns: {{TOTAL_CAMPAIGNS}}
- Total rows ingested: {{TOTAL_ROWS}}
- Data completeness: {{COMPLETENESS_PCT}}%
- Date range: {{DATE_START}} to {{DATE_END}}
- Flagged rows: {{FLAGGED_COUNT}}

---

## Performance Metrics Summary

| Campaign | Impressions | Clicks | Conversions | Spend | Revenue | CTR | CVR | CPA | ROAS |
|---|---|---|---|---|---|---|---|---|---|
{{METRICS_TABLE_ROWS}}

**Account Averages:** CTR: {{AVG_CTR}} | CVR: {{AVG_CVR}} | CPA: ${{AVG_CPA}} | ROAS: {{AVG_ROAS}}

### Anomalies Detected
{{ANOMALIES_LIST}}

---

## Segment Classifications

| Campaign | Tier | Confidence | Root Cause | Primary Lever |
|---|---|---|---|---|
{{SEGMENTS_TABLE_ROWS}}

**Tier Distribution:**
- ⭐ Star: {{STAR_COUNT}} campaigns
- 📈 Growth: {{GROWTH_COUNT}} campaigns
- 👀 Watch: {{WATCH_COUNT}} campaigns
- ⏸️  Pause: {{PAUSE_COUNT}} campaigns

---

## Bid Adjustment Recommendations

| Campaign | Tier | Current Bid | Recommended Bid | Change | Projected ROAS | Projected CPA | Confidence |
|---|---|---|---|---|---|---|---|
{{BIDS_TABLE_ROWS}}

---

## Budget Reallocation Plan

| Campaign | Current Budget | Recommended Budget | Delta | Rationale |
|---|---|---|---|---|
{{BUDGET_TABLE_ROWS}}

**Portfolio Projections:**
- Total budget: ${{TOTAL_BUDGET}} (conserved)
- Current portfolio ROAS: {{CURRENT_PORTFOLIO_ROAS}}
- Projected portfolio ROAS: {{PROJECTED_PORTFOLIO_ROAS}}
- Current portfolio CPA: ${{CURRENT_PORTFOLIO_CPA}}
- Projected portfolio CPA: ${{PROJECTED_PORTFOLIO_CPA}}

---

*See output/executive-summary.md for the executive summary.*
