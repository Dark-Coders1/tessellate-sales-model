import type { MonthlySalesRow } from './contract';

/** Total revenue across the rows. */
export function totalRevenue(rows: MonthlySalesRow[]): number {
  return rows.reduce((sum, row) => sum + row.revenue, 0);
}

/** Gross margin % across the rows. */
export function marginPct(rows: MonthlySalesRow[]): number {
  if (rows.length === 0) return 0;
  return rows.reduce((sum, row) => sum + row.margin_pct, 0) / rows.length;
}

/** Revenue per month, oldest first, for the trend chart. */
export function revenueByMonth(rows: MonthlySalesRow[]): { month: string; revenue: number }[] {
  const byMonth = new Map<string, number>();
  for (const row of rows) {
    byMonth.set(row.month, (byMonth.get(row.month) ?? 0) + row.revenue);
  }
  return [...byMonth.entries()]
    .sort(([a], [b]) => a.localeCompare(b))
    .map(([month, revenue]) => ({ month, revenue }));
}
