const express = require('express');
const {
  getAllJewellery,
  getRecentJewellery,
  getJewelleryById,
  createJewellery,
  updateJewellery,
  deleteJewellery,
} = require('../controllers/jewelleryController');
const { protect } = require('../middleware/authMiddleware');
const upload = require('../middleware/uploadMiddleware');

const router = express.Router();

router.use(protect);

router.get('/', getAllJewellery);
router.get('/recent', getRecentJewellery);
router.get('/:id', getJewelleryById);
router.post('/', upload.single('image'), createJewellery);
router.put('/:id', upload.single('image'), updateJewellery);
router.delete('/:id', deleteJewellery);

module.exports = router;
