import {
  CategoryScale,
  Chart as ChartJS,
  LineController,
  LineElement,
  LinearScale,
  PointElement,
  Tooltip,
} from 'chart.js';
import { Line } from 'react-chartjs-2';

ChartJS.register(CategoryScale, LinearScale, LineController, LineElement, PointElement, Tooltip);

interface TrendChartProps {
  points: { month: string; revenue: number }[];
}

export function TrendChart({ points }: TrendChartProps) {
  return (
    <div className="chart-card">
      <h2>Revenue by month</h2>
      <div className="chart-area">
        <Line
          data={{
            labels: points.map((point) => point.month),
            datasets: [
              {
                label: 'Revenue',
                data: points.map((point) => point.revenue),
                borderColor: '#1f6f8b',
                backgroundColor: '#1f6f8b',
                tension: 0.25,
              },
            ],
          }}
          options={{ responsive: true, maintainAspectRatio: false }}
        />
      </div>
    </div>
  );
}
