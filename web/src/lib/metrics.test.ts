import { describe, expect, it } from 'vitest';
import { filterByUnit, marginPct, revenueByMonth, topCustomers, totalRevenue } from './metrics';
import type { CustomerSalesRow, MonthlySalesRow } from './contract';

// Different revenue per row: costed 1000 at 60% margin and 3000 at 20% margin.
// Weighted margin = (400 + 600) / (1000 + 3000) = 30%. The old average of percentages gave 40%.
const rows: MonthlySalesRow[] = [
  { month: '2026-02', unit: 'WEXCOMBE', revenue_usd: 3500, costed_revenue_usd: 3000, cost_usd: 2400, ns_revenue_usd: 500, fx_unconfirmed: false },
  { month: '2026-01', unit: 'RIDGEBACK', revenue_usd: 1000, costed_revenue_usd: 1000, cost_usd: 400, ns_revenue_usd: 0, fx_unconfirmed: false },
];

describe('metrics', () => {
  it('totals revenue, including non-stock revenue', () => {
    expect(totalRevenue(rows)).toBe(4500);
  });

  it('weights margin % by costed revenue', () => {
    expect(marginPct(rows)).toBeCloseTo(0.3);
  });

  it('returns 0 margin for no rows or no costed revenue', () => {
    expect(marginPct([])).toBe(0);
    expect(marginPct([{ ...rows[0], costed_revenue_usd: 0, cost_usd: 0 }])).toBe(0);
  });

  it('orders months oldest first', () => {
    expect(revenueByMonth(rows)).toEqual([
      { month: '2026-01', revenue: 1000 },
      { month: '2026-02', revenue: 3500 },
    ]);
  });

  it('filters by unit, GROUP keeps every row', () => {
    expect(filterByUnit(rows, 'GROUP')).toHaveLength(2);
    expect(filterByUnit(rows, 'RIDGEBACK').map((r) => r.unit)).toEqual(['RIDGEBACK']);
    expect(totalRevenue(filterByUnit(rows, 'WEXCOMBE'))).toBe(3500);
    expect(
      totalRevenue(filterByUnit(rows, 'RIDGEBACK')) + totalRevenue(filterByUnit(rows, 'WEXCOMBE')),
    ).toBe(totalRevenue(rows));
  });

  it('leaves NS revenue out of the margin denominator', () => {
    // Wexcombe: revenue 3500 includes 500 NS. Margin uses costed 3000: (3000 - 2400) / 3000 = 20%, not 600 / 3500.
    expect(marginPct(filterByUnit(rows, 'WEXCOMBE'))).toBeCloseTo(0.2);
  });

  it('gives finite numbers and no points for empty input', () => {
    expect(Number.isFinite(totalRevenue([]))).toBe(true);
    expect(Number.isFinite(marginPct([]))).toBe(true);
    expect(revenueByMonth([])).toEqual([]);
  });

  // ACME buys from both units under one group id; split it is smaller than BETA, merged it is larger.
  const customers: CustomerSalesRow[] = [
    { unit: 'RIDGEBACK', group_customer_id: 'ACME', group_customer_name: 'Acme', revenue_usd: 600, costed_revenue_usd: 600, cost_usd: 300 },
    { unit: 'WEXCOMBE', group_customer_id: 'ACME', group_customer_name: 'Acme', revenue_usd: 600, costed_revenue_usd: 200, cost_usd: 180 },
    { unit: 'RIDGEBACK', group_customer_id: 'BETA', group_customer_name: 'Beta', revenue_usd: 1000, costed_revenue_usd: 1000, cost_usd: 500 },
    { unit: 'WEXCOMBE', group_customer_id: 'NSONLY', group_customer_name: 'NS only', revenue_usd: 50, costed_revenue_usd: 0, cost_usd: 0 },
  ];

  it('adds merged customers up before ranking, with weighted margin', () => {
    const [first, second] = topCustomers(customers);
    expect(first).toEqual({ name: 'Acme', units: ['RIDGEBACK', 'WEXCOMBE'], revenue: 1200, margin: expect.any(Number) });
    expect(first.margin).toBeCloseTo((800 - 480) / 800); // NS revenue left out of the margin
    expect(second.name).toBe('Beta');
  });

  it('ranks within one unit, limits the list, and gives no margin without costed revenue', () => {
    expect(topCustomers(filterByUnit(customers, 'RIDGEBACK')).map((c) => c.name)).toEqual(['Beta', 'Acme']);
    expect(topCustomers(customers, 1)).toHaveLength(1);
    expect(topCustomers(filterByUnit(customers, 'WEXCOMBE')).find((c) => c.name === 'NS only')?.margin).toBeNull();
  });
});
