const express = require('express');
const { protect } = require('../middleware/authMiddleware');
const { requireAdmin } = require('../middleware/adminMiddleware');
const {
  adminLogin,
  getAdminMe,
  getOverview,
  listStock,
  createStock,
  updateStock,
  restockStock,
  deleteStock,
  listScans,
  updateScan,
  deleteScan,
  listUsers,
  listSupportTickets,
  updateSupportTicket,
} = require('../controllers/adminController');

const router = express.Router();

// Public admin auth route
router.post('/auth/login', adminLogin);

// Protected admin routes
router.use(protect, requireAdmin);

router.get('/auth/me', getAdminMe);
router.get('/overview', getOverview);

// Low Stock Management
router.get('/stock', listStock);
router.post('/stock', createStock);
router.put('/stock/:id', updateStock);
router.patch('/stock/:id/restock', restockStock);
router.delete('/stock/:id', deleteStock);

// Scannings Data Management
router.get('/scans', listScans);
router.patch('/scans/:id', updateScan);
router.delete('/scans/:id', deleteScan);

// Dealers & Support
router.get('/users', listUsers);
router.get('/support', listSupportTickets);
router.patch('/support/:id', updateSupportTicket);

module.exports = router;
