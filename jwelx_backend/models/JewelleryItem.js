const mongoose = require('mongoose');
const { generateLotId } = require('../utils/tokenUtils');

const jewelleryItemSchema = new mongoose.Schema(
  {
    user: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    name: {
      type: String,
      required: [true, 'Jewellery piece name is required'],
      trim: true,
    },
    title: {
      type: String,
      trim: true,
      default: '',
    },
    category: {
      type: String,
      default: 'ESTATE RING',
      trim: true,
    },
    era: {
      type: String,
      default: '',
      trim: true,
    },
    lotId: {
      type: String,
      default: generateLotId,
      trim: true,
    },
    sku: {
      type: String,
      default: '',
      trim: true,
    },
    metal: {
      type: String,
      required: [true, 'Metal code is required'],
      default: 'AU-750',
      trim: true,
    },
    metalPurity: {
      type: String,
      default: '18K GOLD (AU-750)',
      trim: true,
    },
    weight: {
      type: String,
      default: '',
      trim: true,
    },
    primaryStone: {
      type: String,
      default: '',
      trim: true,
    },
    accentStones: {
      type: String,
      default: '',
      trim: true,
    },
    hallmark: {
      type: String,
      default: '',
      trim: true,
    },
    price: {
      type: Number,
      required: [true, 'Valuation price is required'],
      min: 0,
      default: 0,
    },
    currency: {
      type: String,
      default: '£',
      trim: true,
    },
    estimatedMin: {
      type: Number,
      min: 0,
      default: 0,
    },
    estimatedMax: {
      type: Number,
      min: 0,
      default: 0,
    },
    aiConfidence: {
      type: Number,
      min: 0,
      max: 100,
      default: 95,
    },
    isVerified: {
      type: Boolean,
      default: true,
    },
    synced: {
      type: Boolean,
      default: true,
    },
    imageUrl: {
      type: String,
      default: '',
    },
    notes: {
      type: String,
      default: '',
    },
    scanId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'ScanRecord',
      default: null,
    },
  },
  {
    timestamps: true,
  }
);

jewelleryItemSchema.index({ user: 1, createdAt: -1 });
jewelleryItemSchema.index({ name: 'text', lotId: 'text', metal: 'text', hallmark: 'text' });

module.exports = mongoose.model('JewelleryItem', jewelleryItemSchema);
