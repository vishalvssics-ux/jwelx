const express = require('express');
const {
  uploadAndAnalyzeScan,
  analyzeByUrl,
  getScanHistory,
  getScanById,
  cancelScan,
  saveScanToVault,
} = require('../controllers/scanController');
const { protect } = require('../middleware/authMiddleware');
const upload = require('../middleware/uploadMiddleware');

const router = express.Router();

router.use(protect);

router.post('/upload', upload.single('image'), uploadAndAnalyzeScan);
router.post('/analyze', analyzeByUrl);
router.get('/', getScanHistory);
router.get('/:id', getScanById);
router.patch('/:id/cancel', cancelScan);
router.post('/:id/save-to-vault', saveScanToVault);

module.exports = router;
