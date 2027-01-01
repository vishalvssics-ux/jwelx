import { useEffect, useState } from 'react';
import {
  Gem,
  LayoutDashboard,
  PackageOpen,
  ScanSearch,
  Users,
  MessageSquare,
  LogOut,
  RefreshCw,
} from 'lucide-react';
import {
  adminApi,
  clearSession,
  getStoredUser,
  getToken,
  saveSession,
} from './api/adminApi.js';
import LoginPage from './pages/LoginPage.jsx';
import OverviewPage from './pages/OverviewPage.jsx';
import LowStockPage from './pages/LowStockPage.jsx';
import ScansPage from './pages/ScansPage.jsx';
import DealersPage from './pages/DealersPage.jsx';
import SupportPage from './pages/SupportPage.jsx';

const NAV_ITEMS = [
  { id: 'overview', label: 'Overview', icon: LayoutDashboard, subtitle: 'Live vault KPIs, low stock alerts, and scan activity' },
  { id: 'stock', label: 'Low Stock', icon: PackageOpen, subtitle: 'Manage thresholds, restock SKUs, and add inventory' },
  { id: 'scans', label: 'Scannings', icon: ScanSearch, subtitle: 'Review, edit, and moderate AI jewellery scans' },
  { id: 'dealers', label: 'Dealers', icon: Users, subtitle: 'Registered dealer accounts and vault summaries' },
  { id: 'support', label: 'Support', icon: MessageSquare, subtitle: 'Manage verification and recovery support tickets' },
];

export default function App() {
  const [user, setUser] = useState(getStoredUser());
  const [checking, setChecking] = useState(Boolean(getToken()));
  const [activeTab, setActiveTab] = useState('overview');
  const [refreshTick, setRefreshTick] = useState(0);

  useEffect(() => {
    const token = getToken();
    if (!token) {
      setChecking(false);
      return;
    }

    adminApi
      .getMe()
      .then((res) => {
        setUser(res.user);
        saveSession(token, res.user);
      })
      .catch(() => {
        clearSession();
        setUser(null);
      })
      .finally(() => setChecking(false));
  }, []);

  const handleLogin = (token, adminUser) => {
    saveSession(token, adminUser);
    setUser(adminUser);
    setActiveTab('overview');
  };

  const handleLogout = () => {
    clearSession();
    setUser(null);
  };

  if (checking) {
    return (
      <div className="auth-page">
        <div className="auth-card" style={{ textAlign: 'center' }}>
          <p>Loading CaratLens Admin...</p>
        </div>
      </div>
    );
  }

  if (!user) {
    return <LoginPage onLogin={handleLogin} />;
  }

  const currentNav = NAV_ITEMS.find((n) => n.id === activeTab) || NAV_ITEMS[0];

  return (
    <div className="app-shell">
      <aside className="sidebar">
        <div className="sidebar-brand">
          <div className="brand-icon">
            <Gem size={22} />
          </div>
          <div>
            <h2>CaratLens</h2>
            <span>ADMIN CONSOLE</span>
          </div>
        </div>

        <nav className="nav-list">
          {NAV_ITEMS.map((item) => {
            const Icon = item.icon;
            return (
              <button
                key={item.id}
                type="button"
                className={`nav-item ${activeTab === item.id ? 'active' : ''}`}
                onClick={() => setActiveTab(item.id)}
              >
                <Icon size={18} />
                <span>{item.label}</span>
              </button>
            );
          })}
        </nav>

        <div className="sidebar-footer">
          <div className="admin-chip">
            <div className="avatar">{user.initials || 'AD'}</div>
            <div style={{ minWidth: 0 }}>
              <div className="name">{user.fullName || 'Admin'}</div>
              <div className="email">{user.email}</div>
            </div>
          </div>
          <button type="button" className="btn btn-outline btn-block" onClick={handleLogout}>
            <LogOut size={15} />
            Sign Out
          </button>
        </div>
      </aside>

      <div className="main-area">
        <header className="topbar">
          <div>
            <h1>{currentNav.label}</h1>
            <p>{currentNav.subtitle}</p>
          </div>
          <button
            type="button"
            className="btn btn-outline"
            onClick={() => setRefreshTick((t) => t + 1)}
          >
            <RefreshCw size={15} />
            Refresh
          </button>
        </header>

        <main className="page-content">
          {activeTab === 'overview' && (
            <OverviewPage
              key={`overview-${refreshTick}`}
              onNavigate={setActiveTab}
            />
          )}
          {activeTab === 'stock' && (
            <LowStockPage key={`stock-${refreshTick}`} />
          )}
          {activeTab === 'scans' && (
            <ScansPage key={`scans-${refreshTick}`} />
          )}
          {activeTab === 'dealers' && (
            <DealersPage key={`dealers-${refreshTick}`} />
          )}
          {activeTab === 'support' && (
            <SupportPage key={`support-${refreshTick}`} />
          )}
        </main>
      </div>
    </div>
  );
}
