/**
 * The shape of public/data/sales_monthly.json, written by model/build.py.
 *
 * All money is USD, outside customers only (intercompany removed), so every
 * value can be added across rows. Ratios are worked out on the page from the
 * sums, never stored per row (DESIGN.md section 5).
 */
export interface MonthlySalesRow {
  /** Calendar month, YYYY-MM. */
  month: string;
  /** Business unit: RIDGEBACK or WEXCOMBE. */
  unit: string;
  /** Net revenue, USD. */
  revenue_usd: number;
  /** Revenue from lines that have a cost (excludes Wexcombe NS lines), USD. */
  costed_revenue_usd: number;
  /** Cost of the costed lines, USD. */
  cost_usd: number;
  /** Revenue from Wexcombe non-stock lines with no cost, USD. */
  ns_revenue_usd: number;
  /** True if any GBP rate used for this row is not confirmed by finance. */
  fx_unconfirmed: boolean;
}

export interface SalesMonthlyFile {
  /** Latest _fivetran_synced in the raw data (ISO-8601 UTC). */
  data_loaded_at: string;
  currency: 'USD';
  rows: MonthlySalesRow[];
}
