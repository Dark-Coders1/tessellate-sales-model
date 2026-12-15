/**
 * The shape of public/data/sales_monthly.json, the file the page reads.
 *
 * In production this would be an API over the serving database. Here it is a
 * static file that your model exports. You own this contract: change it if it
 * does not serve the page well, and say why in your notes.
 */
export interface MonthlySalesRow {
  /** Calendar month, YYYY-MM. */
  month: string;
  /** Business unit. */
  unit: string;
  /** Currency of `revenue`. */
  currency: string;
  /** Net revenue for the unit in the month. */
  revenue: number;
  /** Gross margin as a fraction of revenue, 0 to 1. */
  margin_pct: number;
}

export interface SalesMonthlyFile {
  generated_at: string;
  rows: MonthlySalesRow[];
}
