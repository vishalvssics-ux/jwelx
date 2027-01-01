const API_BASE = import.meta.env.VITE_API_BASE_URL || '';
const TOKEN_KEY = 'caratlens_admin_token';
const USER_KEY = 'caratlens_admin_user';

export const getToken = () => localStorage.getItem(TOKEN_KEY);
export const getStoredUser = () => {
  try {
    const raw = localStorage.getItem(USER_KEY);
    return raw ? JSON.parse(raw) : null;
  } catch {
    return null;
  }
};

export const saveSession = (token, user) => {
  localStorage.setItem(TOKEN_KEY, token);
  localStorage.setItem(USER_KEY, JSON.stringify(user));
};

export const clearSession = () => {
  localStorage.removeItem(TOKEN_KEY);
  localStorage.removeItem(USER_KEY);
};

export const resolveImageUrl = (path) => {
  if (!path) return '';
  if (path.startsWith('http://') || path.startsWith('https://')) return path;
  if (path.startsWith('/uploads/')) return `${API_BASE}${path}`;
  return path;
};

async function request(path, options = {}) {
  const token = getToken();
  const headers = {
    'Content-Type': 'application/json',
    Accept: 'application/json',
    ...(options.headers || {}),
  };

  if (token) {
    headers.Authorization = `Bearer ${token}`;
  }

  const res = await fetch(`${API_BASE}${path}`, {
    ...options,
    headers,
  });

  let body = {};
  try {
    body = await res.json();
  } catch {
    body = { message: `Server returned status ${res.status}` };
  }

  if (!res.ok) {
    const err = new Error(body.message || `Request failed (${res.status})`);
    err.status = res.status;
    throw err;
  }

  return body;
}

export const adminApi = {
  // Auth
  login: (email, password) =>
    request('/api/admin/auth/login', {
      method: 'POST',
      body: JSON.stringify({ email, password }),
    }),
  getMe: () => request('/api/admin/auth/me'),

  // Overview
  getOverview: () => request('/api/admin/overview'),

  // Low Stock
  listStock: (params = {}) => {
    const qs = new URLSearchParams();
    if (params.status) qs.set('status', params.status);
    if (params.metal) qs.set('metal', params.metal);
    if (params.q) qs.set('q', params.q);
    return request(`/api/admin/stock?${qs.toString()}`);
  },
  createStock: (payload) =>
    request('/api/admin/stock', {
      method: 'POST',
      body: JSON.stringify(payload),
    }),
  updateStock: (id, payload) =>
    request(`/api/admin/stock/${id}`, {
      method: 'PUT',
      body: JSON.stringify(payload),
    }),
  restockStock: (id, quantity = 1) =>
    request(`/api/admin/stock/${id}/restock`, {
      method: 'PATCH',
      body: JSON.stringify({ quantity }),
    }),
  deleteStock: (id) =>
    request(`/api/admin/stock/${id}`, {
      method: 'DELETE',
    }),

  // Scannings
  listScans: (params = {}) => {
    const qs = new URLSearchParams();
    if (params.status) qs.set('status', params.status);
    if (params.captureMode) qs.set('captureMode', params.captureMode);
    if (params.saved) qs.set('saved', params.saved);
    if (params.q) qs.set('q', params.q);
    return request(`/api/admin/scans?${qs.toString()}`);
  },
  updateScan: (id, payload) =>
    request(`/api/admin/scans/${id}`, {
      method: 'PATCH',
      body: JSON.stringify(payload),
    }),
  deleteScan: (id) =>
    request(`/api/admin/scans/${id}`, {
      method: 'DELETE',
    }),

  // Dealers & Support
  listUsers: () => request('/api/admin/users'),
  listSupport: () => request('/api/admin/support'),
  updateSupport: (id, status) =>
    request(`/api/admin/support/${id}`, {
      method: 'PATCH',
      body: JSON.stringify({ status }),
    }),
};
