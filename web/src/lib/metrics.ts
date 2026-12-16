import type { CustomerSalesRow, MonthlySalesRow } from './contract';

/** Total revenue across the rows, USD. */
export function totalRevenue(rows: MonthlySalesRow[]): number {
  return rows.reduce((sum, row) => sum + row.revenue_usd, 0);
}

/** Gross margin % across the rows: sum first, then divide (weighted). Costed lines only. */
export function marginPct(rows: Pick<MonthlySalesRow, 'costed_revenue_usd' | 'cost_usd'>[]): number {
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
export function filterByUnit<Row extends { unit: string }>(rows: Row[], unit: UnitChoice): Row[] {
  return unit === 'GROUP' ? rows : rows.filter((row) => row.unit === unit);
}

export interface TopCustomer {
  name: string;
  units: string[];
  revenue: number;
  /** null when the customer has no costed revenue (only NS lines), so no margin can be shown. */
  margin: number | null;
}

/** Largest customers by revenue. Rows of one group customer are added up first, so merged customers count once (A6). */
export function topCustomers(rows: CustomerSalesRow[], limit = 5): TopCustomer[] {
  const byCustomer = new Map<string, CustomerSalesRow[]>();
  for (const row of rows) {
    byCustomer.set(row.group_customer_id, [...(byCustomer.get(row.group_customer_id) ?? []), row]);
  }
  return [...byCustomer.values()]
    .map((customerRows) => ({
      name: customerRows[0].group_customer_name,
      units: customerRows.map((row) => row.unit).sort(),
      revenue: customerRows.reduce((sum, row) => sum + row.revenue_usd, 0),
      margin: customerRows.some((row) => row.costed_revenue_usd !== 0) ? marginPct(customerRows) : null,
    }))
    .sort((a, b) => b.revenue - a.revenue || a.name.localeCompare(b.name))
    .slice(0, limit);
}
