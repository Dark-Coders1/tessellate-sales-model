import type { MonthlySalesRow } from './contract';

/** Total revenue across the rows, USD. */
export function totalRevenue(rows: MonthlySalesRow[]): number {
  return rows.reduce((sum, row) => sum + row.revenue_usd, 0);
}

/** Gross margin % across the rows: sum first, then divide (weighted). Costed lines only. */
export function marginPct(rows: MonthlySalesRow[]): number {
  const costedRevenue = rows.reduce((sum, row) => sum + row.costed_revenue_usd, 0);
  const cost = rows.reduce((sum, row) => sum + row.cost_usd, 0);
  return costedRevenue === 0 ? 0 : (costedRevenue - cost) / costedRevenue;
}

/** Revenue per month, oldest first, for the trend chart. */
export function revenueByMonth(rows: MonthlySalesRow[]): { month: string; revenue: number }[] {
  const byMonth = new Map<string, number>();
  for (const row of rows) {
    byMonth.set(row.month, (byMonth.get(row.month) ?? 0) + row.revenue_usd);
  }
  return [...byMonth.entries()]
    .sort(([monthA], [monthB]) => monthA.localeCompare(monthB))
    .map(([month, revenue]) => ({ month, revenue }));
}

export type UnitChoice = 'GROUP' | 'RIDGEBACK' | 'WEXCOMBE';

/** Rows for one company, or all rows for 'GROUP'. */
export function filterByUnit(rows: MonthlySalesRow[], unit: UnitChoice): MonthlySalesRow[] {
  return unit === 'GROUP' ? rows : rows.filter((row) => row.unit === unit);
}
