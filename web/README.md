# Group sales page

React 19, TypeScript, Vite, Chart.js. Needs Node 20 or later.

```bash
npm install
npm run dev        # http://localhost:5173
npm run typecheck
npm test
npm run build
```

The page reads `public/data/sales_monthly.json`. The file there now is sample data; replace it with an export
from your model. Its shape is described in `src/lib/contract.ts`, and you are free to change it.

This app was written quickly and has not been reviewed. You own it now.
