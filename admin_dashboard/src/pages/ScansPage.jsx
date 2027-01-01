import { useEffect, useState } from 'react';
import { Search, Gem, Eye, Trash2, X } from 'lucide-react';
import { adminApi, resolveImageUrl } from '../api/adminApi.js';

export default function ScansPage() {
  const [items, setItems] = useState([]);
  const [summary, setSummary] = useState({
    total: 0,
    completed: 0,
    processing: 0,
    cancelled: 0,
    failed: 0,
    savedToVault: 0,
  });
  const [statusFilter, setStatusFilter] = useState('all');
  const [modeFilter, setModeFilter] = useState('all');
  const [savedFilter, setSavedFilter] = useState('all');
  const [query, setQuery] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [selectedScan, setSelectedScan] = useState(null);
  const [editForm, setEditForm] = useState(null);
  const [saving, setSaving] = useState(false);

  const loadScans = async () => {
    setLoading(true);
    setError('');
    try {
      const res = await adminApi.listScans({
        status: statusFilter,
        captureMode: modeFilter,
        saved: savedFilter,
        q: query,
      });
      setItems(res.items || []);
      if (res.summary) setSummary(res.summary);
    } catch (err) {
      setError(err.message || 'Failed to load scans');
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    const timer = setTimeout(loadScans, 200);
    return () => clearTimeout(timer);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [statusFilter, modeFilter, savedFilter, query]);

  const openDetailModal = (scan) => {
    setSelectedScan(scan);
    setEditForm({
      status: scan.status,
      title: scan.result?.title || '',
      metalPurity: scan.result?.metalPurity || '',
      primaryStone: scan.result?.primaryStone || '',
      hallmark: scan.result?.hallmark || '',
      recommendedPrice: scan.result?.recommendedPrice || 0,
      matchConfidence: scan.result?.matchConfidence || 0,
    });
  };

  const handleSave = async (e) => {
    e.preventDefault();
    if (!selectedScan || !editForm) return;
    setSaving(true);
    setError('');
    try {
      await adminApi.updateScan(selectedScan.id, {
        status: editForm.status,
        result: {
          title: editForm.title,
          metalPurity: editForm.metalPurity,
          primaryStone: editForm.primaryStone,
          hallmark: editForm.hallmark,
          recommendedPrice: Number(editForm.recommendedPrice) || 0,
          matchConfidence: Math.min(100, Math.max(0, Number(editForm.matchConfidence) || 0)),
        },
      });
      setSelectedScan(null);
      await loadScans();
    } catch (err) {
      setError(err.message || 'Failed to update scan');
    } finally {
      setSaving(false);
    }
  };

  const handleDelete = async (scan) => {
    if (!window.confirm('Delete this scan record permanently?')) return;
    try {
      await adminApi.deleteScan(scan.id);
      if (selectedScan?.id === scan.id) setSelectedScan(null);
      await loadScans();
    } catch (err) {
      setError(err.message || 'Failed to delete scan');
    }
  };

  return (
    <>
      <div className="card">
        <div className="toolbar">
          <div className="toolbar-left">
            <div className="filter-tabs">
              {[
                { key: 'all', label: `All (${summary.total})` },
                { key: 'completed', label: `Completed (${summary.completed})` },
                { key: 'processing', label: `Processing (${summary.processing})` },
                { key: 'cancelled', label: `Cancelled (${summary.cancelled})` },
                { key: 'failed', label: `Failed (${summary.failed})` },
              ].map((tab) => (
                <button
                  key={tab.key}
                  type="button"
                  className={`tab-btn ${statusFilter === tab.key ? 'active' : ''}`}
                  onClick={() => setStatusFilter(tab.key)}
                >
                  {tab.label}
                </button>
              ))}
            </div>
          </div>

          <div className="toolbar-left">
            <select
              className="select"
              style={{ width: 'auto' }}
              value={modeFilter}
              onChange={(e) => setModeFilter(e.target.value)}
            >
              <option value="all">All Modes</option>
              <option value="Full Piece">Full Piece</option>
              <option value="Hallmark">Hallmark</option>
              <option value="Gemstone">Gemstone</option>
              <option value="Gallery">Gallery</option>
            </select>
            <select
              className="select"
              style={{ width: 'auto' }}
              value={savedFilter}
              onChange={(e) => setSavedFilter(e.target.value)}
            >
              <option value="all">All ({summary.savedToVault} saved)</option>
              <option value="true">Saved to Vault</option>
              <option value="false">Not Saved</option>
            </select>
            <div className="search-box">
              <Search size={15} />
              <input
                type="text"
                className="input"
                placeholder="Search title, metal, stone..."
                value={query}
                onChange={(e) => setQuery(e.target.value)}
              />
            </div>
          </div>
        </div>
      </div>

      {error && <div className="alert-error">{error}</div>}

      <div className="card">
        {loading ? (
          <div className="empty-state">Loading AI scan records...</div>
        ) : items.length === 0 ? (
          <div className="empty-state">No scan records match the selected filters.</div>
        ) : (
          <div className="table-wrap">
            <table>
              <thead>
                <tr>
                  <th>Scan Result</th>
                  <th>Dealer</th>
                  <th>Mode</th>
                  <th>Match</th>
                  <th>Valuation</th>
                  <th>Vault</th>
                  <th>Status</th>
                  <th>Actions</th>
                </tr>
              </thead>
              <tbody>
                {items.map((scan) => {
                  const img = resolveImageUrl(scan.imageUrl);
                  return (
                    <tr key={scan.id}>
                      <td>
                        <div className="item-cell">
                          {img ? (
                            <img src={img} alt={scan.result?.title || 'Scan'} className="thumb" />
                          ) : (
                            <div className="thumb" style={{ display: 'grid', placeItems: 'center' }}>
                              <Gem size={16} color="#64748b" />
                            </div>
                          )}
                          <div>
                            <div className="cell-title">{scan.result?.title || 'Untitled Scan'}</div>
                            <div className="cell-sub">{scan.result?.metalPurity || '-'} · {scan.relativeTime}</div>
                          </div>
                        </div>
                      </td>
                      <td>
                        <div className="cell-title">{scan.dealer?.businessName || scan.dealer?.fullName || 'Dealer'}</div>
                        <div className="cell-sub">{scan.dealer?.vaultCode || ''}</div>
                      </td>
                      <td>{scan.captureMode}</td>
                      <td><strong>{scan.result?.matchConfidence || 0}%</strong></td>
                      <td>{scan.result?.estimatedRangeDisplay || (scan.result?.recommendedPrice ? `£${scan.result.recommendedPrice}` : '-')}</td>
                      <td>
                        <span className={`badge ${scan.savedToVault ? 'badge-blue' : 'badge-low'}`}>
                          {scan.savedToVault ? 'Saved' : 'Draft'}
                        </span>
                      </td>
                      <td>
                        <span className={`badge badge-${scan.status}`}>{scan.status}</span>
                      </td>
                      <td>
                        <div className="actions-cell">
                          <button
                            type="button"
                            className="btn btn-outline btn-sm"
                            onClick={() => openDetailModal(scan)}
                            title="Inspect & Edit"
                          >
                            <Eye size={13} />
                          </button>
                          <button
                            type="button"
                            className="btn btn-danger btn-sm"
                            onClick={() => handleDelete(scan)}
                            title="Delete scan"
                          >
                            <Trash2 size={13} />
                          </button>
                        </div>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        )}
      </div>

      {selectedScan && editForm && (
        <div className="modal-backdrop" onClick={() => setSelectedScan(null)}>
          <div className="modal" onClick={(e) => e.stopPropagation()}>
            <div className="modal-header">
              <h3>Manage Scan Appraisal</h3>
              <button
                type="button"
                className="btn btn-outline btn-sm"
                onClick={() => setSelectedScan(null)}
              >
                <X size={15} />
              </button>
            </div>

            {resolveImageUrl(selectedScan.imageUrl) && (
              <img
                src={resolveImageUrl(selectedScan.imageUrl)}
                alt={editForm.title}
                className="preview-img"
              />
            )}

            <form onSubmit={handleSave}>
              <div className="field">
                <label>Piece Title</label>
                <input
                  className="input"
                  value={editForm.title}
                  onChange={(e) => setEditForm({ ...editForm, title: e.target.value })}
                />
              </div>
              <div className="form-grid">
                <div className="field">
                  <label>Status</label>
                  <select
                    className="select"
                    value={editForm.status}
                    onChange={(e) => setEditForm({ ...editForm, status: e.target.value })}
                  >
                    <option value="completed">Completed</option>
                    <option value="processing">Processing</option>
                    <option value="cancelled">Cancelled</option>
                    <option value="failed">Failed</option>
                  </select>
                </div>
                <div className="field">
                  <label>Match Confidence (%)</label>
                  <input
                    type="number"
                    min="0"
                    max="100"
                    className="input"
                    value={editForm.matchConfidence}
                    onChange={(e) => setEditForm({ ...editForm, matchConfidence: e.target.value })}
                  />
                </div>
                <div className="field">
                  <label>Metal & Purity</label>
                  <input
                    className="input"
                    value={editForm.metalPurity}
                    onChange={(e) => setEditForm({ ...editForm, metalPurity: e.target.value })}
                  />
                </div>
                <div className="field">
                  <label>Primary Stone</label>
                  <input
                    className="input"
                    value={editForm.primaryStone}
                    onChange={(e) => setEditForm({ ...editForm, primaryStone: e.target.value })}
                  />
                </div>
                <div className="field">
                  <label>Hallmark</label>
                  <input
                    className="input"
                    value={editForm.hallmark}
                    onChange={(e) => setEditForm({ ...editForm, hallmark: e.target.value })}
                  />
                </div>
                <div className="field">
                  <label>Recommended Price (£)</label>
                  <input
                    type="number"
                    min="0"
                    className="input"
                    value={editForm.recommendedPrice}
                    onChange={(e) => setEditForm({ ...editForm, recommendedPrice: e.target.value })}
                  />
                </div>
              </div>
              <div className="modal-actions">
                <button
                  type="button"
                  className="btn btn-danger"
                  onClick={() => handleDelete(selectedScan)}
                >
                  Delete
                </button>
                <button
                  type="button"
                  className="btn btn-outline"
                  onClick={() => setSelectedScan(null)}
                >
                  Cancel
                </button>
                <button type="submit" className="btn btn-primary" disabled={saving}>
                  {saving ? 'Saving...' : 'Save Changes'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </>
  );
}
