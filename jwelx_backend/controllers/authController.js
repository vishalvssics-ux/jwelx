const User = require('../models/User');
const JewelleryItem = require('../models/JewelleryItem');
const { generateToken, generateOTP } = require('../utils/tokenUtils');

const OTP_WINDOW_MS = (parseInt(process.env.OTP_EXPIRES_MINUTES, 10) || 15) * 60 * 1000;

// POST /api/auth/register
const register = async (req, res, next) => {
  try {
    const { fullName, businessName, email, password, agreeTerms, phone } = req.body;

    if (!fullName || !businessName || !email || !password) {
      return res.status(400).json({
        success: false,
        message: 'Please fill all fields (fullName, businessName, email, password)',
      });
    }

    if (password.length < 8 || !/\d/.test(password)) {
      return res.status(400).json({
        success: false,
        message: 'Password must be at least 8 characters and include at least one number',
      });
    }

    if (agreeTerms === false) {
      return res.status(400).json({
        success: false,
        message: 'Please accept Terms of Service and Vault Privacy Policy',
      });
    }

    const normalizedEmail = email.trim().toLowerCase();
    const existing = await User.findOne({ email: normalizedEmail });
    if (existing) {
      return res.status(409).json({
        success: false,
        message: 'An account with this work email already exists',
      });
    }

    const otp = generateOTP();
    const user = await User.create({
      fullName,
      businessName,
      email: normalizedEmail,
      password,
      phone: phone || '',
      agreeTerms: true,
      verificationOTP: otp,
      verificationOTPExpires: new Date(Date.now() + OTP_WINDOW_MS),
    });

    const token = generateToken(user._id, user.tokenVersion);

    res.status(201).json({
      success: true,
      message: 'Vault account created. Please verify your email with the 6-digit code.',
      token,
      user: user.toSafeProfile(),
      ...(process.env.NODE_ENV !== 'production' ? { devOtp: otp } : {}),
    });
  } catch (error) {
    next(error);
  }
};

// POST /api/auth/login
const login = async (req, res, next) => {
  try {
    const { email, password, biometricDeviceKey } = req.body;

    if (!email || !password) {
      return res.status(400).json({
        success: false,
        message: 'Please enter email and password',
      });
    }

    const user = await User.findOne({ email: email.trim().toLowerCase() }).select(
      '+password +biometricDeviceKey'
    );
    if (!user) {
      return res.status(401).json({
        success: false,
        message: 'Invalid email or password',
      });
    }

    const isMatch = await user.comparePassword(password);
    if (!isMatch) {
      return res.status(401).json({
        success: false,
        message: 'Invalid email or password',
      });
    }

    user.lastLoginAt = new Date();
    if (biometricDeviceKey && user.biometricEnabled) {
      user.biometricDeviceKey = String(biometricDeviceKey);
    }
    await user.save({ validateBeforeSave: false });

    const token = generateToken(user._id, user.tokenVersion);

    res.json({
      success: true,
      message: 'Signed in to Vault successfully',
      token,
      user: user.toSafeProfile(),
    });
  } catch (error) {
    next(error);
  }
};

// POST /api/auth/biometric-login
const biometricLogin = async (req, res, next) => {
  try {
    const { email, biometricDeviceKey } = req.body;

    if (!email) {
      return res.status(400).json({
        success: false,
        message: 'Work email is required for biometric sign-in',
      });
    }

    const user = await User.findOne({ email: email.trim().toLowerCase() }).select('+biometricDeviceKey');
    if (!user) {
      return res.status(404).json({
        success: false,
        message: 'Dealer account not found',
      });
    }

    if (!user.biometricEnabled) {
      return res.status(403).json({
        success: false,
        message: 'Biometric unlock is disabled for this account',
      });
    }

    if (
      user.biometricDeviceKey &&
      (!biometricDeviceKey || user.biometricDeviceKey !== String(biometricDeviceKey))
    ) {
      return res.status(401).json({
        success: false,
        message: 'Biometric device verification failed. Please sign in with password once on this device.',
      });
    }

    user.lastLoginAt = new Date();
    await user.save({ validateBeforeSave: false });

    const token = generateToken(user._id, user.tokenVersion);

    res.json({
      success: true,
      message: 'Biometric authentication successful',
      token,
      user: user.toSafeProfile(),
    });
  } catch (error) {
    next(error);
  }
};

// POST /api/auth/verify-email
const verifyEmail = async (req, res, next) => {
  try {
    const { email, otp } = req.body;

    if (!email || !otp || String(otp).length !== 6) {
      return res.status(400).json({
        success: false,
        message: 'Please provide email and a valid 6-digit verification code',
      });
    }

    const user = await User.findOne({ email: email.trim().toLowerCase() }).select(
      '+verificationOTP +verificationOTPExpires'
    );

    if (!user) {
      return res.status(404).json({
        success: false,
        message: 'Account not found for this email',
      });
    }

    if (!user.verificationOTP || user.verificationOTP !== String(otp)) {
      return res.status(400).json({
        success: false,
        message: 'Invalid verification code',
      });
    }

    if (user.verificationOTPExpires && user.verificationOTPExpires < new Date()) {
      return res.status(400).json({
        success: false,
        message: 'Verification code has expired. Please request a new code.',
      });
    }

    user.isEmailVerified = true;
    user.verificationOTP = null;
    user.verificationOTPExpires = null;
    await user.save({ validateBeforeSave: false });

    const token = generateToken(user._id, user.tokenVersion);

    res.json({
      success: true,
      message: 'Email verified successfully. AI hallmark exports and vault sync unlocked.',
      token,
      user: user.toSafeProfile(),
    });
  } catch (error) {
    next(error);
  }
};

// POST /api/auth/resend-otp
const resendOtp = async (req, res, next) => {
  try {
    const { email } = req.body;
    if (!email) {
      return res.status(400).json({
        success: false,
        message: 'Email is required',
      });
    }

    const user = await User.findOne({ email: email.trim().toLowerCase() });
    if (!user) {
      return res.status(404).json({
        success: false,
        message: 'Account not found for this email',
      });
    }

    const otp = generateOTP();
    user.verificationOTP = otp;
    user.verificationOTPExpires = new Date(Date.now() + OTP_WINDOW_MS);
    await user.save({ validateBeforeSave: false });

    res.json({
      success: true,
      message: 'A new 6-digit verification code has been sent',
      ...(process.env.NODE_ENV !== 'production' ? { devOtp: otp } : {}),
    });
  } catch (error) {
    next(error);
  }
};

// PUT /api/auth/change-email
const changeEmail = async (req, res, next) => {
  try {
    const { currentEmail, newEmail } = req.body;
    if (!currentEmail || !newEmail || !newEmail.includes('@')) {
      return res.status(400).json({
        success: false,
        message: 'Please provide valid currentEmail and newEmail',
      });
    }

    const normalizedNew = newEmail.trim().toLowerCase();
    const conflict = await User.findOne({ email: normalizedNew });
    if (conflict) {
      return res.status(409).json({
        success: false,
        message: 'That email address is already in use',
      });
    }

    const user = await User.findOne({ email: currentEmail.trim().toLowerCase() });
    if (!user) {
      return res.status(404).json({
        success: false,
        message: 'Account not found',
      });
    }

    const otp = generateOTP();
    user.email = normalizedNew;
    user.isEmailVerified = false;
    user.verificationOTP = otp;
    user.verificationOTPExpires = new Date(Date.now() + OTP_WINDOW_MS);
    await user.save();

    res.json({
      success: true,
      message: 'Email updated. A new verification code has been issued.',
      user: user.toSafeProfile(),
      ...(process.env.NODE_ENV !== 'production' ? { devOtp: otp } : {}),
    });
  } catch (error) {
    next(error);
  }
};

// POST /api/auth/forgot-password
const forgotPassword = async (req, res, next) => {
  try {
    const { email } = req.body;
    if (!email) {
      return res.status(400).json({
        success: false,
        message: 'Work email is required',
      });
    }

    const user = await User.findOne({ email: email.trim().toLowerCase() });
    if (!user) {
      return res.status(404).json({
        success: false,
        message: 'No vault account found with that work email',
      });
    }

    const otp = generateOTP();
    user.resetPasswordOTP = otp;
    user.resetPasswordOTPExpires = new Date(Date.now() + OTP_WINDOW_MS);
    await user.save({ validateBeforeSave: false });

    res.json({
      success: true,
      message: '6-digit recovery code sent. Code expires in 15 minutes.',
      expiresInMinutes: parseInt(process.env.OTP_EXPIRES_MINUTES, 10) || 15,
      ...(process.env.NODE_ENV !== 'production' ? { devOtp: otp } : {}),
    });
  } catch (error) {
    next(error);
  }
};

// POST /api/auth/reset-password
const resetPassword = async (req, res, next) => {
  try {
    const { email, otp, newPassword } = req.body;

    if (!email || !otp || !newPassword) {
      return res.status(400).json({
        success: false,
        message: 'Email, 6-digit recovery code, and newPassword are required',
      });
    }

    if (newPassword.length < 8 || !/\d/.test(newPassword)) {
      return res.status(400).json({
        success: false,
        message: 'New password must be at least 8 characters with one number',
      });
    }

    const user = await User.findOne({ email: email.trim().toLowerCase() }).select(
      '+resetPasswordOTP +resetPasswordOTPExpires +password'
    );

    if (!user) {
      return res.status(404).json({
        success: false,
        message: 'Account not found',
      });
    }

    if (!user.resetPasswordOTP || user.resetPasswordOTP !== String(otp)) {
      return res.status(400).json({
        success: false,
        message: 'Invalid recovery code',
      });
    }

    if (user.resetPasswordOTPExpires && user.resetPasswordOTPExpires < new Date()) {
      return res.status(400).json({
        success: false,
        message: 'Recovery code has expired. Please request a new one.',
      });
    }

    user.password = newPassword;
    user.resetPasswordOTP = null;
    user.resetPasswordOTPExpires = null;
    await user.save();

    res.json({
      success: true,
      message: 'Password reset successfully. You can now sign in with your new password.',
    });
  } catch (error) {
    next(error);
  }
};

// POST /api/auth/verify-reset-otp
const verifyResetOtp = async (req, res, next) => {
  try {
    const { email, otp } = req.body;

    if (!email || !otp || String(otp).length !== 6) {
      return res.status(400).json({
        success: false,
        message: 'Please provide email and a valid 6-digit recovery code',
      });
    }

    const user = await User.findOne({ email: email.trim().toLowerCase() }).select(
      '+resetPasswordOTP +resetPasswordOTPExpires'
    );

    if (!user) {
      return res.status(404).json({
        success: false,
        message: 'Account not found',
      });
    }

    if (!user.resetPasswordOTP || user.resetPasswordOTP !== String(otp)) {
      return res.status(400).json({
        success: false,
        message: 'Invalid recovery code',
      });
    }

    if (user.resetPasswordOTPExpires && user.resetPasswordOTPExpires < new Date()) {
      return res.status(400).json({
        success: false,
        message: 'Recovery code has expired. Please request a new one.',
      });
    }

    res.json({
      success: true,
      message: 'Recovery code verified. Please set your new password.',
    });
  } catch (error) {
    next(error);
  }
};

// GET /api/auth/me
const getMe = async (req, res, next) => {
  try {
    res.json({
      success: true,
      user: req.user.toSafeProfile(),
    });
  } catch (error) {
    next(error);
  }
};

// POST /api/auth/logout
const logout = async (req, res, next) => {
  try {
    const syncedPieces = await JewelleryItem.countDocuments({
      user: req.user._id,
      synced: true,
    });
    const unsavedPieces = await JewelleryItem.countDocuments({
      user: req.user._id,
      synced: false,
    });

    req.user.tokenVersion = (req.user.tokenVersion || 0) + 1;
    await req.user.save({ validateBeforeSave: false });

    res.json({
      success: true,
      message: 'Logged out of Vault successfully',
      session: {
        email: req.user.email,
        vaultCode: req.user.vaultCode,
        syncedPieces,
        unsavedAppraisals: unsavedPieces,
      },
    });
  } catch (error) {
    next(error);
  }
};

module.exports = {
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
};
