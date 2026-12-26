const crypto = require('crypto');
const jwt = require('jsonwebtoken');

const generateToken = (userId, tokenVersion = 0) => {
  const secret = process.env.JWT_SECRET || 'jwelx_default_dev_secret';
  const expiresIn = process.env.JWT_EXPIRES_IN || '7d';

  return jwt.sign({ id: userId, tokenVersion }, secret, { expiresIn });
};

const generateOTP = () => {
  return crypto.randomInt(100000, 1000000).toString();
};

const generateVaultCode = () => {
  const num = crypto.randomInt(1000, 10000);
  return `CL-${num}`;
};

const generateLotId = () => {
  const num = crypto.randomInt(1000, 10000);
  return `LOT-${num}`;
};

const getInitials = (fullName = '') => {
  const parts = fullName.trim().split(/\s+/).filter(Boolean);
  if (parts.length === 0) return 'CL';
  if (parts.length === 1) return parts[0].substring(0, 2).toUpperCase();
  return (parts[0][0] + parts[parts.length - 1][0]).toUpperCase();
};

const formatRelativeTime = (date) => {
  if (!date) return 'Just now';
  const now = new Date();
  const diffMs = now.getTime() - new Date(date).getTime();
  const diffMins = Math.floor(diffMs / 60000);
  const diffHours = Math.floor(diffMs / 3600000);
  const diffDays = Math.floor(diffMs / 86400000);

  if (diffMins < 1) return 'Just now';
  if (diffMins < 60) return `${diffMins}m ago`;
  if (diffHours < 24) return `${diffHours}h ago`;
  if (diffDays === 1) return 'Yesterday';
  return `${diffDays}d ago`;
};

module.exports = {
  generateToken,
  generateOTP,
  generateVaultCode,
  generateLotId,
  getInitials,
  formatRelativeTime,
};
