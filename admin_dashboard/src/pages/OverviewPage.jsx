import { useEffect, useState } from 'react';
import {
  Users,
  Gem,
  AlertTriangle,
  ScanSearch,
  Wallet,
  MessageSquare,
  ArrowRight,
} from 'lucide-react';
import { adminApi, resolveImageUrl } from '../api/adminApi.js';

export default function OverviewPage({ onNavigate }) {
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  useEffect(() => {
    setLoading(true);
    setError('');
    adminApi
      .getOverview()
      .then((res) => setData(res))
      .catch((err) => setError(err.message || 'Failed to load overview'))
      .finally(() => setLoading(false));
  }, []);

  if (loading) {
    return <div className="card empty-state">Loading overview metrics...</div>;
  }

  if (error) {
    return <div className="alert-error">{error}</div>;
  }

  const { kpis, scanTrend = [], metalBreakdown = [], alertPreview = [], recentScans = [] } = data || {};
  const maxTrend = Math.max(1, ...scanTrend.map((d) => d.count));
  const totalMetalCount = Math.max(1, metalBreakdown.reduce((acc, m) => acc + m.count, 0));

  return (
    <>
      <section className="kpi-grid">
        <div className="card kpi-card">
          <div className="kpi-top">
            <span>Total Vault Valuation</span>
            <div className="kpi-icon success"><Wallet size={17} /></div>
          </div>
          <div className="kpi-value">{kpis.formattedVaultValuation}</div>
          <div className="kpi-sub">{kpis.totalPieces} cataloged jewellery pieces</div>
        </div>

        <div className="card kpi-card">
          <div className="kpi-top">
            <span>Low Stock Alerts</span>
            <div className="kpi-icon danger"><AlertTriangle size={17} /></div>
          </div>
          <div className="kpi-value">{kpis.lowStockAlerts}</div>
          <div className="kpi-sub">
            {kpis.criticalStockCount} critical · {kpis.lowStockCount} low · {kpis.inStockCount} healthy
          </div>
        </div>

        <div className="card kpi-card">
          <div className="kpi-top">
            <span>Total AI Scannings</span>
            <div className="kpi-icon"><ScanSearch size={17} /></div>
          </div>
          <div className="kpi-value">{kpis.totalScans}</div>
          <div className="kpi-sub">
            {kpis.savedScans} saved to vault · {kpis.avgConfidence}% avg match
          </div>
        </div>

        <div className="card kpi-card">
          <div className="kpi-top">
            <span>Active Dealers</span>
            <div className="kpi-icon warning"><Users size={17} /></div>
          </div>
          <div className="kpi-value">{kpis.totalDealers}</div>
          <div className="kpi-sub">
            {kpis.verifiedDealers} verified · {kpis.openTickets} open tickets
          </div>
        </div>
      </section>

      <section className="two-col">
        <div className="card">
          <div className="card-header">
            <h3 className="card-title">Scan Activity (Last 7 Days)</h3>
            <span className="badge badge-blue">{kpis.completedScans} completed</span>
          </div>
          <div className="bar-chart">
            {scanTrend.map((day) => {
              const heightPct = Math.round((day.count / maxTrend) * 100);
              return (
                <div className="bar-col" key={day.date}>
                  <span className="bar-count">{day.count}</span>
                  <div className="bar-track">
                    <div
                      className="bar-fill"
                      style={{ height: `${day.count > 0 ? Math.max(heightPct, 10) : 0}%` }}
                    />
                  </div>
                  <span className="bar-label">{day.label}</span>
                </div>
              );
            })}
          </div>
        </div>

        <div className="card">
          <div className="card-header">
            <h3 className="card-title">Stock Metal Breakdown</h3>
            <span className="badge badge-blue">{kpis.totalStockSkus} SKUs</span>
          </div>
          {metalBreakdown.length === 0 ? (
            <div className="empty-state">No stock SKUs yet</div>
          ) : (
            <div className="progress-list">
              {metalBreakdown.map((m) => {
                const pct = Math.round((m.count / totalMetalCount) * 100);
                return (
                  <div key={m.metal}>
                    <div className="progress-row-head">
                      <span>{m.metal}</span>
                      <strong>{m.count} ({pct}%)</strong>
                    </div>
                    <div className="progress-track">
                      <div className="progress-fill" style={{ width: `${pct}%` }} />
                    </div>
                  </div>
                );
              })}
            </div>
          )}
        </div>
      </section>

      <section className="two-col">
        <div className="card">
          <div className="card-header">
            <h3 className="card-title">Priority Low Stock Alerts</h3>
            <button
              type="button"
              className="btn btn-outline btn-sm"
              onClick={() => onNavigate('stock')}
            >
              Manage <ArrowRight size={14} />
            </button>
          </div>
          {alertPreview.length === 0 ? (
            <div className="empty-state">All stock thresholds are healthy!</div>
          ) : (
            <div className="table-wrap">
              <table>
                <thead>
                  <tr>
                    <th>SKU / Item</th>
                    <th>Qty / Min</th>
                    <th>Status</th>
                  </tr>
                </thead>
                <tbody>
                  {alertPreview.map((item) => (
                    <tr key={item.id}>
                      <td>
                        <div className="cell-title">{item.name}</div>
                        <div className="cell-sub">
                          {item.sku} · {item.dealer?.businessName || item.dealer?.fullName || 'Dealer'}
                        </div>
                      </td>
                      <td>{item.quantity} / {item.minimum}</td>
                      <td>
                        <span className={`badge ${item.status === 'Critical' ? 'badge-critical' : 'badge-low'}`}>
                          {item.status}
                        </span>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </div>

        <div className="card">
          <div className="card-header">
            <h3 className="card-title">Recent AI Scannings</h3>
            <button
              type="button"
              className="btn btn-outline btn-sm"
              onClick={() => onNavigate('scans')}
            >
              View All <ArrowRight size={14} />
            </button>
          </div>
          {recentScans.length === 0 ? (
            <div className="empty-state">No scans recorded yet</div>
          ) : (
            <div className="table-wrap">
              <table>
                <thead>
                  <tr>
                    <th>Scan</th>
                    <th>Match</th>
                    <th>Status</th>
                  </tr>
                </thead>
                <tbody>
                  {recentScans.map((scan) => {
                    const img = resolveImageUrl(scan.imageUrl);
                    return (
                      <tr key={scan.id}>
                        <td>
                          <div className="item-cell">
                            {img ? (
                              <img src={img} alt={scan.title} className="thumb" />
                            ) : (
                              <div className="thumb" style={{ display: 'grid', placeItems: 'center' }}>
                                <Gem size={16} color="#64748b" />
                              </div>
                            )}
                            <div>
                              <div className="cell-title">{scan.title}</div>
                              <div className="cell-sub">{scan.captureMode} · {scan.relativeTime}</div>
                            </div>
                          </div>
                        </td>
                        <td>{scan.matchConfidence}%</td>
                        <td>
                          <span className={`badge badge-${scan.status}`}>
                            {scan.status}
                          </span>
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          )}
        </div>
      </section>

      <section className="card" style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: 12 }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
          <div className="kpi-icon"><MessageSquare size={17} /></div>
          <div>
            <div className="cell-title">{kpis.openTickets} open support tickets</div>
            <div className="cell-sub">{kpis.totalTickets} total dealer support requests logged</div>
          </div>
        </div>
        <button
          type="button"
          className="btn btn-outline btn-sm"
          onClick={() => onNavigate('support')}
        >
          Open Support Queue
        </button>
      </section>
    </>
  );
}
