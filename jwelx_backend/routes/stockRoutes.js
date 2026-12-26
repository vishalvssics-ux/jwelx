const express = require('express');
const {
  getAllStock,
  getLowStock,
  getStockById,
  createStockItem,
  updateStockItem,
  restockItem,
  recordSale,
  deleteStockItem,
} = require('../controllers/stockController');
const { protect } = require('../middleware/authMiddleware');

const router = express.Router();

router.use(protect);

router.get('/', getAllStock);
router.get('/low', getLowStock);
router.get('/:id', getStockById);
router.post('/', createStockItem);
router.put('/:id', updateStockItem);
router.patch('/:id/restock', restockItem);
router.patch('/:id/sell', recordSale);
router.delete('/:id', deleteStockItem);

module.exports = router;
