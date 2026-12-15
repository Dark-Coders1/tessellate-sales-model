import { describe, expect, it } from 'vitest';
import { marginPct, revenueByMonth, totalRevenue } from './metrics';
import type { MonthlySalesRow } from './contract';

const rows: MonthlySalesRow[] = [
  { month: '2026-02', unit: 'RIDGEBACK', currency: 'USD', revenue: 1000, margin_pct: 0.4 },
  { month: '2026-01', unit: 'RIDGEBACK', currency: 'USD', revenue: 1000, margin_pct: 0.6 },
];

describe('metrics', () => {
  it('totals revenue', () => {
    expect(totalRevenue(rows)).toBe(2000);
  });

  it('works out margin %', () => {
    expect(marginPct(rows)).toBeCloseTo(0.5);
  });

  it('orders months oldest first', () => {
    expect(revenueByMonth(rows).map((r) => r.month)).toEqual(['2026-01', '2026-02']);
  });
});
