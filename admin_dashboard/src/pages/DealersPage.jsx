import { useEffect, useState } from 'react';
import { adminApi } from '../api/adminApi.js';

export default function DealersPage() {
  const [users, setUsers] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  useEffect(() => {
    adminApi
      .listUsers()
      .then((res) => setUsers(res.items || []))
      .catch((err) => setError(err.message || 'Failed to load dealers'))
      .finally(() => setLoading(false));
  }, []);

  if (error) return <div className="alert-error">{error}</div>;

  return (
    <div className="card">
      <div className="card-header">
        <h3 className="card-title">Registered Accounts ({users.length})</h3>
      </div>
      {loading ? (
        <div className="empty-state">Loading dealers...</div>
      ) : users.length === 0 ? (
        <div className="empty-state">No accounts found.</div>
      ) : (
        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>Dealer</th>
                <th>Vault Code</th>
                <th>Role</th>
                <th>Pieces</th>
                <th>Vault Value</th>
                <th>Scans</th>
                <th>Stock SKUs</th>
                <th>Verified</th>
              </tr>
            </thead>
            <tbody>
              {users.map((u) => (
                <tr key={u.id}>
                  <td>
                    <div className="cell-title">{u.fullName}</div>
                    <div className="cell-sub">{u.businessName} · {u.email}</div>
                  </td>
                  <td><span className="badge badge-blue">{u.vaultCode}</span></td>
                  <td style={{ textTransform: 'capitalize' }}>{u.role || 'dealer'}</td>
                  <td>{u.piecesCount}</td>
                  <td>{u.formattedVaultValue}</td>
                  <td>{u.scansCount}</td>
                  <td>{u.stockSkusCount}</td>
                  <td>
                    <span className={`badge ${u.isEmailVerified ? 'badge-ok' : 'badge-low'}`}>
                      {u.isEmailVerified ? 'Verified' : 'Pending'}
                    </span>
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
