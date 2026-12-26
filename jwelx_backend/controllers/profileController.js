const User = require('../models/User');
const JewelleryItem = require('../models/JewelleryItem');

// GET /api/profile
const getProfile = async (req, res, next) => {
  try {
    const totalPieces = await JewelleryItem.countDocuments({ user: req.user._id });
    const unsavedAppraisals = await JewelleryItem.countDocuments({
      user: req.user._id,
      synced: false,
    });

    res.json({
      success: true,
      profile: req.user.toSafeProfile(),
      vaultSync: {
        totalPieces,
        unsavedAppraisals,
        statusMessage:
          unsavedAppraisals === 0
            ? `All ${totalPieces} pieces synced — no unsaved appraisals`
            : `${unsavedAppraisals} unsaved appraisals pending sync`,
      },
    });
  } catch (error) {
    next(error);
  }
};

// PUT /api/profile
const updateProfile = async (req, res, next) => {
  try {
    const { fullName, businessName, email, phone } = req.body;
    const user = await User.findById(req.user._id);

    if (!user) {
      return res.status(404).json({ success: false, message: 'User not found' });
    }

    if (email && email.trim().toLowerCase() !== user.email) {
      const normalized = email.trim().toLowerCase();
      const exists = await User.findOne({ email: normalized, _id: { $ne: user._id } });
      if (exists) {
        return res.status(409).json({
          success: false,
          message: 'Work email is already associated with another account',
        });
      }
      user.email = normalized;
    }

    if (fullName !== undefined) user.fullName = fullName;
    if (businessName !== undefined) user.businessName = businessName;
    if (phone !== undefined) user.phone = phone;

    await user.save();

    res.json({
      success: true,
      message: 'Profile changes saved',
      profile: user.toSafeProfile(),
    });
  } catch (error) {
    next(error);
  }
};

// PUT /api/profile/password
const changePassword = async (req, res, next) => {
  try {
    const { currentPassword, newPassword } = req.body;

    if (!newPassword) {
      return res.status(400).json({
        success: false,
        message: 'New password is required',
      });
    }

    if (newPassword.length < 8 || !/\d/.test(newPassword)) {
      return res.status(400).json({
        success: false,
        message: 'Password must be at least 8 characters and include one number',
      });
    }

    const user = await User.findById(req.user._id).select('+password');
    if (currentPassword) {
      const matches = await user.comparePassword(currentPassword);
      if (!matches) {
        return res.status(401).json({
          success: false,
          message: 'Current password is incorrect',
        });
      }
    }

    user.password = newPassword;
    await user.save();

    res.json({
      success: true,
      message: 'Password updated successfully',
      profile: user.toSafeProfile(),
    });
  } catch (error) {
    next(error);
  }
};

// PATCH /api/profile/biometric
const toggleBiometric = async (req, res, next) => {
  try {
    const { biometricEnabled, biometricDeviceKey } = req.body;

    if (typeof biometricEnabled !== 'boolean') {
      return res.status(400).json({
        success: false,
        message: 'biometricEnabled must be a boolean',
      });
    }

    const user = await User.findById(req.user._id).select('+biometricDeviceKey');
    user.biometricEnabled = biometricEnabled;
    if (biometricDeviceKey !== undefined) {
      user.biometricDeviceKey = biometricDeviceKey;
    }
    await user.save({ validateBeforeSave: false });

    res.json({
      success: true,
      message: biometricEnabled ? 'Biometric unlock enabled' : 'Biometric unlock disabled',
      profile: user.toSafeProfile(),
    });
  } catch (error) {
    next(error);
  }
};

module.exports = {
  getProfile,
  updateProfile,
  changePassword,
  toggleBiometric,
};
