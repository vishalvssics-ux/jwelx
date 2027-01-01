require('dotenv').config();

const path = require('path');
const express = require('express');
const cors = require('cors');
const morgan = require('morgan');
const mongoose = require('mongoose');

const connectDB = require('./config/db');
const { notFound, errorHandler } = require('./middleware/errorMiddleware');

// Route modules
const authRoutes = require('./routes/authRoutes');
const profileRoutes = require('./routes/profileRoutes');
const dashboardRoutes = require('./routes/dashboardRoutes');
const jewelleryRoutes = require('./routes/jewelleryRoutes');
const stockRoutes = require('./routes/stockRoutes');
const scanRoutes = require('./routes/scanRoutes');
const supportRoutes = require('./routes/supportRoutes');
const adminRoutes = require('./routes/adminRoutes');

const app = express();

// Core middleware
app.use(cors());
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true }));
if (process.env.NODE_ENV !== 'test') {
  app.use(morgan('dev'));
}

// Serve uploaded jewellery images
app.use('/uploads', express.static(path.join(__dirname, 'uploads')));

// Root & Health routes
app.get('/', (req, res) => {
  res.json({
    success: true,
    service: 'Jwelx / CaratLens Assay Vault API',
    version: 'v4.2',
    endpoints: {
      health: '/api/health',
      auth: '/api/auth',
      profile: '/api/profile',
      dashboard: '/api/dashboard',
      jewellery: '/api/jewellery',
      stock: '/api/stock',
      scans: '/api/scans',
      support: '/api/support',
      admin: '/api/admin',
    },
  });
});

app.get('/api/health', (req, res) => {
  const dbStates = {
    0: 'disconnected',
    1: 'connected',
    2: 'connecting',
    3: 'disconnecting',
  };

  res.json({
    success: true,
    status: 'ok',
    version: 'v4.2',
    database: dbStates[mongoose.connection.readyState] || 'unknown',
    timestamp: new Date().toISOString(),
  });
});

// Mount API routes
app.use('/api/auth', authRoutes);
app.use('/api/profile', profileRoutes);
app.use('/api/dashboard', dashboardRoutes);
app.use('/api/jewellery', jewelleryRoutes);
app.use('/api/stock', stockRoutes);
app.use('/api/scans', scanRoutes);
app.use('/api/support', supportRoutes);
app.use('/api/admin', adminRoutes);

// 404 & Error handling middleware
app.use(notFound);
app.use(errorHandler);

const PORT = process.env.PORT || 5000;

const startServer = async () => {
  try {
    await connectDB();
  } catch (err) {
    console.warn(
      'Starting Express server without an active MongoDB connection. Check MONGO_URI or start mongod to enable database operations.'
    );
  }

  app.listen(PORT, () => {
    console.log(`Jwelx backend running on http://localhost:${PORT}`);
  });
};

if (require.main === module) {
  startServer();
}

module.exports = app;

