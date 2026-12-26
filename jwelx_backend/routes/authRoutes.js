const express = require('express');
const {
  register,
  login,
  biometricLogin,
  verifyEmail,
  resendOtp,
  changeEmail,
  forgotPassword,
  verifyResetOtp,
  resetPassword,
  getMe,
  logout,
} = require('../controllers/authController');
const { protect } = require('../middleware/authMiddleware');

const router = express.Router();

router.post('/register', register);
router.post('/login', login);
router.post('/biometric-login', biometricLogin);
router.post('/verify-email', verifyEmail);
router.post('/resend-otp', resendOtp);
router.put('/change-email', changeEmail);
router.post('/forgot-password', forgotPassword);
router.post('/verify-reset-otp', verifyResetOtp);
router.post('/reset-password', resetPassword);
router.get('/me', protect, getMe);
router.post('/logout', protect, logout);

module.exports = router;
