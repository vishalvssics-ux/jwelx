import { useEffect, useState } from 'react';
import { Search, Plus, Pencil, Trash2, X } from 'lucide-react';
import { adminApi } from '../api/adminApi.js';

const EMPTY_FORM = {
  name: '',
  sku: '',
  category: 'Rings',
  metal: '18k Gold',
  metalCode: 'AU-750',
  quantity: 1,
  minimum: 5,
};

export default function LowStockPage() {
  const [items, setItems] = useState([]);
  const [summary, setSummary] = useState({ total: 0, alerts: 0, critical: 0, low: 0, inStock: 0 });
  const [statusFilter, setStatusFilter] = useState('low_only');
  const [query, setQuery] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [modalOpen, setModalOpen] = useState(false);
  const [editingItem, setEditingItem] = useState(null);
  const [form, setForm] = useState(EMPTY_FORM);
  const [saving, setSaving] = useState(false);

  const loadStock = async (status = statusFilter, q = query) => {
    setLoading(true);
    setError('');
    try {
      const res = await adminApi.listStock({ status, q });
      setItems(res.items || []);
      if (res.summary) setSummary(res.summary);
    } catch (err) {
      setError(err.message || 'Failed to load stock items');
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    const timer = setTimeout(() => {
      loadStock(statusFilter, query);
    }, 200);
    return () => clearTimeout(timer);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [statusFilter, query]);

  const openCreateModal = () => {
    setEditingItem(null);
    setForm(EMPTY_FORM);
    setModalOpen(true);
  };

  const openEditModal = (item) => {
    setEditingItem(item);
    setForm({
      name: item.name,
      sku: item.sku,
      category: item.category || 'Rings',
      metal: item.metal || '18k Gold',
      metalCode: item.metalCode || 'AU-750',
      quantity: item.quantity,
      minimum: item.minimum,
    });
    setModalOpen(true);
  };

  const handleSave = async (e) => {
    e.preventDefault();
    setSaving(true);
    setError('');
    try {
      const payload = {
        ...form,
        quantity: Number(form.quantity),
        minimum: Number(form.minimum),
      };
      if (editingItem) {
        await adminApi.updateStock(editingItem.id, payload);
      } else {
        await adminApi.createStock(payload);
      }
      setModalOpen(false);
      await loadStock();
    } catch (err) {
      setError(err.message || 'Failed to save stock item');
    } finally {
      setSaving(false);
    }
  };

  const handleRestock = async (item, qty = 1) => {
    try {
      await adminApi.restockStock(item.id, qty);
      await loadStock();
    } catch (err) {
      setError(err.message || 'Failed to update stock quantity');
    }
  };

  const handleDelete = async (item) => {
    if (!window.confirm(`Delete SKU "${item.sku}" (${item.name})?`)) return;
    try {
      await adminApi.deleteStock(item.id);
      await loadStock();
    } catch (err) {
      setError(err.message || 'Failed to delete stock item');
    }
  };

  return (
    <>
      <div className="card">
        <div className="toolbar">
          <div className="toolbar-left">
            <div className="filter-tabs">
              {[
                { key: 'low_only', label: `Alerts (${summary.alerts})` },
                { key: 'all', label: `All (${summary.total})` },
                { key: 'Critical', label: `Critical (${summary.critical})` },
                { key: 'Low', label: `Low (${summary.low})` },
                { key: 'In Stock', label: `In Stock (${summary.inStock})` },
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
            <div className="search-box">
              <Search size={15} />
              <input
                type="text"
                className="input"
                placeholder="Search SKU, name, metal..."
                value={query}
                onChange={(e) => setQuery(e.target.value)}
              />
            </div>
            <button type="button" className="btn btn-primary" onClick={openCreateModal}>
              <Plus size={16} />
              Add SKU
            </button>
          </div>
        </div>
      </div>

      {error && <div className="alert-error">{error}</div>}

      <div className="card">
        {loading ? (
          <div className="empty-state">Loading stock inventory...</div>
        ) : items.length === 0 ? (
          <div className="empty-state">No stock items match the selected filter.</div>
        ) : (
          <div className="table-wrap">
            <table>
              <thead>
                <tr>
                  <th>Item / SKU</th>
                  <th>Dealer</th>
                  <th>Metal</th>
                  <th>Qty / Min</th>
                  <th>Status</th>
                  <th>Last Updated</th>
                  <th>Actions</th>
                </tr>
              </thead>
              <tbody>
                {items.map((item) => (
                  <tr key={item.id}>
                    <td>
                      <div className="cell-title">{item.name}</div>
                      <div className="cell-sub">{item.sku} · {item.category}</div>
                    </td>
                    <td>
                      <div className="cell-title">{item.dealer?.businessName || item.dealer?.fullName || 'Dealer'}</div>
                      <div className="cell-sub">{item.dealer?.vaultCode || ''}</div>
                    </td>
                    <td>{item.metal} ({item.metalCode})</td>
                    <td><strong>{item.quantity}</strong> / {item.minimum}</td>
                    <td>
                      <span
                        className={`badge ${
                          item.status === 'Critical'
                            ? 'badge-critical'
                            : item.status === 'Low'
                            ? 'badge-low'
                            : 'badge-ok'
                        }`}
                      >
                        {item.status}
                      </span>
                    </td>
                    <td>{item.lastSold}</td>
                    <td>
                      <div className="actions-cell">
                        <button
                          type="button"
                          className="btn btn-outline btn-sm"
                          onClick={() => handleRestock(item, 1)}
                        >
                          +1
                        </button>
                        <button
                          type="button"
                          className="btn btn-outline btn-sm"
                          onClick={() => handleRestock(item, 5)}
                        >
                          +5
                        </button>
                        <button
                          type="button"
                          className="btn btn-outline btn-sm"
                          onClick={() => openEditModal(item)}
                          title="Edit SKU"
                        >
                          <Pencil size={13} />
                        </button>
                        <button
                          type="button"
                          className="btn btn-danger btn-sm"
                          onClick={() => handleDelete(item)}
                          title="Delete SKU"
                        >
                          <Trash2 size={13} />
                        </button>
                      </div>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>

      {modalOpen && (
        <div className="modal-backdrop" onClick={() => setModalOpen(false)}>
          <div className="modal" onClick={(e) => e.stopPropagation()}>
            <div className="modal-header">
              <h3>{editingItem ? 'Edit Stock SKU' : 'Add Stock SKU'}</h3>
              <button
                type="button"
                className="btn btn-outline btn-sm"
                onClick={() => setModalOpen(false)}
              >
                <X size={15} />
              </button>
            </div>
            <form onSubmit={handleSave}>
              <div className="form-grid">
                <div className="field">
                  <label>Item name</label>
                  <input
                    className="input"
                    value={form.name}
                    onChange={(e) => setForm({ ...form, name: e.target.value })}
                    required
                  />
                </div>
                <div className="field">
                  <label>SKU</label>
                  <input
                    className="input"
                    value={form.sku}
                    onChange={(e) => setForm({ ...form, sku: e.target.value })}
                    required
                  />
                </div>
                <div className="field">
                  <label>Category</label>
                  <input
                    className="input"
                    value={form.category}
                    onChange={(e) => setForm({ ...form, category: e.target.value })}
                  />
                </div>
                <div className="field">
                  <label>Metal</label>
                  <input
                    className="input"
                    value={form.metal}
                    onChange={(e) => setForm({ ...form, metal: e.target.value })}
                  />
                </div>
                <div className="field">
                  <label>Metal code</label>
                  <input
                    className="input"
                    value={form.metalCode}
                    onChange={(e) => setForm({ ...form, metalCode: e.target.value })}
                  />
                </div>
                <div className="field">
                  <label>Current quantity</label>
                  <input
                    type="number"
                    min="0"
                    className="input"
                    value={form.quantity}
                    onChange={(e) => setForm({ ...form, quantity: e.target.value })}
                    required
                  />
                </div>
                <div className="field">
                  <label>Minimum threshold</label>
                  <input
                    type="number"
                    min="1"
                    className="input"
                    value={form.minimum}
                    onChange={(e) => setForm({ ...form, minimum: e.target.value })}
                    required
                  />
                </div>
              </div>
              <div className="modal-actions">
                <button
                  type="button"
                  className="btn btn-outline"
                  onClick={() => setModalOpen(false)}
                >
                  Cancel
                </button>
                <button type="submit" className="btn btn-primary" disabled={saving}>
                  {saving ? 'Saving...' : editingItem ? 'Save Changes' : 'Create SKU'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </>
  );
}
