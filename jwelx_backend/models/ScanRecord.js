const mongoose = require('mongoose');

const scanRecordSchema = new mongoose.Schema(
  {
    user: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    imageUrl: {
      type: String,
      required: [true, 'Image path or URL is required'],
    },
    originalFileName: {
      type: String,
      default: '',
    },
    captureMode: {
      type: String,
      enum: ['Full Piece', 'Hallmark', 'Gemstone', 'Gallery'],
      default: 'Full Piece',
    },
    zoomLevel: {
      type: Number,
      default: 2.0,
    },
    enhanced: {
      type: Boolean,
      default: false,
    },
    rotation: {
      type: Number,
      default: 0,
    },
    modelVersion: {
      type: String,
      default: 'CARAT-V4.2',
    },
    status: {
      type: String,
      enum: ['processing', 'completed', 'cancelled', 'failed'],
      default: 'completed',
    },
    progress: {
      type: Number,
      min: 0,
      max: 100,
      default: 100,
    },
    stages: {
      metalDetection: {
        status: { type: String, default: 'COMPLETED' },
        detectedValue: { type: String, default: '18K AU' },
      },
      gemstoneMatching: {
        status: { type: String, default: 'COMPLETED' },
        detectedValue: { type: String, default: '' },
      },
      valuationRange: {
        status: { type: String, default: 'COMPLETED' },
        detectedValue: { type: String, default: '' },
      },
    },
    result: {
      title: { type: String, default: '' },
      shortName: { type: String, default: '' },
      subtitle: { type: String, default: '' },
      category: { type: String, default: '' },
      era: { type: String, default: '' },
      metalCode: { type: String, default: '' },
      metalPurity: { type: String, default: '' },
      primaryStone: { type: String, default: '' },
      accentStones: { type: String, default: '' },
      hallmark: { type: String, default: '' },
      weight: { type: String, default: '' },
      estimatedMin: { type: Number, default: 0 },
      estimatedMax: { type: Number, default: 0 },
      recommendedPrice: { type: Number, default: 0 },
      estimatedRangeDisplay: { type: String, default: '' },
      currency: { type: String, default: '£' },
      matchConfidence: { type: Number, default: 0 },
    },
    savedToVault: {
      type: Boolean,
      default: false,
    },
    jewelleryItemId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'JewelleryItem',
      default: null,
    },
  },
  {
    timestamps: true,
  }
);

module.exports = mongoose.model('ScanRecord', scanRecordSchema);
