import { useEffect, useState } from 'react';
import { adminApi } from '../api/adminApi.js';

export default function SupportPage() {
  const [tickets, setTickets] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  const loadTickets = async () => {
    setLoading(true);
    setError('');
    try {
      const res = await adminApi.listSupport();
      setTickets(res.items || []);
    } catch (err) {
      setError(err.message || 'Failed to load support tickets');
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    loadTickets();
  }, []);

  const handleStatusChange = async (id, status) => {
    try {
      await adminApi.updateSupport(id, status);
      await loadTickets();
    } catch (err) {
      setError(err.message || 'Failed to update ticket status');
    }
  };

  if (error) return <div className="alert-error">{error}</div>;

  return (
    <div className="card">
      <div className="card-header">
        <h3 className="card-title">Support Tickets ({tickets.length})</h3>
      </div>
      {loading ? (
        <div className="empty-state">Loading support tickets...</div>
      ) : tickets.length === 0 ? (
        <div className="empty-state">No support tickets submitted.</div>
      ) : (
        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>From</th>
                <th>Subject & Message</th>
                <th>Received</th>
                <th>Status</th>
              </tr>
            </thead>
            <tbody>
              {tickets.map((t) => (
                <tr key={t.id}>
                  <td>
                    <div className="cell-title">{t.email}</div>
                  </td>
                  <td>
                    <div className="cell-title">{t.subject}</div>
                    <div className="cell-sub">{t.message}</div>
                  </td>
                  <td>{t.relativeTime}</td>
                  <td>
                    <select
                      className="select"
                      style={{ width: 140 }}
                      value={t.status}
                      onChange={(e) => handleStatusChange(t.id, e.target.value)}
                    >
                      <option value="open">Open</option>
                      <option value="in_progress">In Progress</option>
                      <option value="resolved">Resolved</option>
                    </select>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </div>
  );
}
