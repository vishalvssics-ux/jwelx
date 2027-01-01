const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const { generateVaultCode, getInitials } = require('../utils/tokenUtils');

const userSchema = new mongoose.Schema(
  {
    fullName: {
      type: String,
      required: [true, 'Full name is required'],
      trim: true,
    },
    businessName: {
      type: String,
      required: [true, 'Business or vault name is required'],
      trim: true,
    },
    email: {
      type: String,
      required: [true, 'Work email is required'],
      unique: true,
      lowercase: true,
      trim: true,
      match: [/\S+@\S+\.\S+/, 'Please provide a valid email address'],
    },
    password: {
      type: String,
      required: [true, 'Password is required'],
      minlength: [8, 'Password must be at least 8 characters'],
      select: false,
    },
    phone: {
      type: String,
      default: '',
      trim: true,
    },
    role: {
      type: String,
      enum: ['dealer', 'admin'],
      default: 'dealer',
    },
    vaultCode: {
      type: String,
      unique: true,
      default: generateVaultCode,
    },
    agreeTerms: {
      type: Boolean,
      default: true,
    },
    isEmailVerified: {
      type: Boolean,
      default: false,
    },
    biometricEnabled: {
      type: Boolean,
      default: true,
    },
    biometricDeviceKey: {
      type: String,
      default: null,
      select: false,
    },
    verificationOTP: {
      type: String,
      default: null,
      select: false,
    },
    verificationOTPExpires: {
      type: Date,
      default: null,
      select: false,
    },
    resetPasswordOTP: {
      type: String,
      default: null,
      select: false,
    },
    resetPasswordOTPExpires: {
      type: Date,
      default: null,
      select: false,
    },
    passwordUpdatedAt: {
      type: Date,
      default: Date.now,
    },
    lastLoginAt: {
      type: Date,
      default: null,
    },
    tokenVersion: {
      type: Number,
      default: 0,
    },
  },
  {
    timestamps: true,
    toJSON: { virtuals: true },
    toObject: { virtuals: true },
  }
);

userSchema.virtual('initials').get(function () {
  return getInitials(this.fullName);
});

userSchema.pre('save', async function (next) {
  if (!this.isModified('password')) return next();

  const salt = await bcrypt.genSalt(10);
  this.password = await bcrypt.hash(this.password, salt);
  this.passwordUpdatedAt = new Date();
  next();
});

userSchema.methods.comparePassword = async function (candidatePassword) {
  return bcrypt.compare(candidatePassword, this.password);
};

userSchema.methods.toSafeProfile = function () {
  const daysSincePasswordUpdate = Math.max(
    0,
    Math.floor((Date.now() - new Date(this.passwordUpdatedAt || this.createdAt).getTime()) / 86400000)
  );

  return {
    id: this._id,
    fullName: this.fullName,
    initials: getInitials(this.fullName),
    businessName: this.businessName,
    email: this.email,
    phone: this.phone,
    vaultCode: this.vaultCode,
    role: this.role || 'dealer',
    isEmailVerified: this.isEmailVerified,
    biometricEnabled: this.biometricEnabled,
    passwordUpdatedAt: this.passwordUpdatedAt,
    passwordUpdatedLabel:
      daysSincePasswordUpdate === 0
        ? 'Updated today'
        : `Last updated ${daysSincePasswordUpdate} days ago`,
    lastLoginAt: this.lastLoginAt,
    createdAt: this.createdAt,
  };
};

module.exports = mongoose.model('User', userSchema);
