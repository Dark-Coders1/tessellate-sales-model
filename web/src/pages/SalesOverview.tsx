import { useEffect, useState } from 'react';
import { KpiTile } from '../components/KpiTile';
import { TrendChart } from '../components/TrendChart';
import type { MonthlySalesRow, SalesMonthlyFile } from '../lib/contract';
import { formatPct, formatUsd } from '../lib/format';
import { marginPct, revenueByMonth, totalRevenue } from '../lib/metrics';

export function SalesOverview() {
  const [rows, setRows] = useState<MonthlySalesRow[]>([]);

  useEffect(() => {
    fetch('/data/sales_monthly.json')
      .then((response) => response.json())
      .then((file: SalesMonthlyFile) => setRows(file.rows));
  }, []);

  return (
    <div className="page">
      <h1>Group sales</h1>
      <div className="kpi-row">
        <KpiTile label="Group revenue" value={formatUsd(totalRevenue(rows))} />
        <KpiTile label="Gross margin" value={formatPct(marginPct(rows))} />
      </div>
      <TrendChart points={revenueByMonth(rows)} />
    </div>
  );
}
