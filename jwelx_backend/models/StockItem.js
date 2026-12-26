const mongoose = require('mongoose');

const stockItemSchema = new mongoose.Schema(
  {
    user: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    name: {
      type: String,
      required: [true, 'Stock item name is required'],
      trim: true,
    },
    sku: {
      type: String,
      required: [true, 'SKU is required'],
      trim: true,
      uppercase: true,
    },
    category: {
      type: String,
      default: 'Rings',
      trim: true,
    },
    metal: {
      type: String,
      default: '18k Gold',
      trim: true,
    },
    metalCode: {
      type: String,
      default: 'AU-750',
      trim: true,
      uppercase: true,
    },
    quantity: {
      type: Number,
      required: true,
      min: 0,
      default: 0,
    },
    minimum: {
      type: Number,
      required: true,
      min: 1,
      default: 5,
    },
    status: {
      type: String,
      enum: ['Critical', 'Low', 'In Stock'],
      default: 'Low',
    },
    lastSoldAt: {
      type: Date,
      default: Date.now,
    },
    imageUrl: {
      type: String,
      default: '',
    },
    iconName: {
      type: String,
      default: 'diamond',
    },
  },
  {
    timestamps: true,
  }
);

stockItemSchema.index({ user: 1, sku: 1 }, { unique: true });

// Automatically compute Critical / Low / In Stock status based on quantity vs minimum
stockItemSchema.pre('save', function (next) {
  if (this.quantity <= 1 || this.quantity <= Math.floor(this.minimum * 0.25)) {
    this.status = 'Critical';
  } else if (this.quantity < this.minimum) {
    this.status = 'Low';
  } else {
    this.status = 'In Stock';
  }
  next();
});

module.exports = mongoose.model('StockItem', stockItemSchema);
