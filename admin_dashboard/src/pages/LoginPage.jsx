import { useState } from 'react';
import { Gem, ShieldCheck } from 'lucide-react';
import { adminApi } from '../api/adminApi.js';

export default function LoginPage({ onLogin }) {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');

  const handleSubmit = async (e) => {
    e.preventDefault();
    setError('');
    setLoading(true);
    try {
      const res = await adminApi.login(email.trim(), password);
      onLogin(res.token, res.user);
    } catch (err) {
      setError(err.message || 'Sign-in failed');
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="auth-page">
      <div className="auth-card">
        <div className="auth-brand">
          <div className="brand-icon">
            <Gem size={22} />
          </div>
          <div>
            <h1>CaratLens</h1>
            <p>ASSAY VAULT ADMIN</p>
          </div>
        </div>

        <h2 className="auth-title">Admin Sign In</h2>
        <p className="auth-subtitle">
          Manage low stock alerts, AI scannings, and vault overview across all dealers.
        </p>

        {error && (
          <div className="alert-error" style={{ marginBottom: 14 }}>
            {error}
          </div>
        )}

        <form onSubmit={handleSubmit}>
          <div className="field">
            <label htmlFor="admin-email">Admin email</label>
            <input
              id="admin-email"
              type="email"
              className="input"
              placeholder="admin@caratlens.com"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              required
            />
          </div>

          <div className="field">
            <label htmlFor="admin-password">Password</label>
            <input
              id="admin-password"
              type="password"
              className="input"
              placeholder="Enter admin password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              required
            />
          </div>

          <button
            type="submit"
            className="btn btn-primary btn-block"
            disabled={loading}
          >
            <ShieldCheck size={16} />
            {loading ? 'Signing in...' : 'Sign In to Admin Console'}
          </button>
        </form>
      </div>
    </div>
  );
}
