const express = require('express');
const {
  getProfile,
  updateProfile,
  changePassword,
  toggleBiometric,
} = require('../controllers/profileController');
const { protect } = require('../middleware/authMiddleware');

const router = express.Router();

router.use(protect);

router.get('/', getProfile);
router.put('/', updateProfile);
router.put('/password', changePassword);
router.patch('/biometric', toggleBiometric);

module.exports = router;
