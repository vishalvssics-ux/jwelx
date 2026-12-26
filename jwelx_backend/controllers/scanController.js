const ScanRecord = require('../models/ScanRecord');
const JewelleryItem = require('../models/JewelleryItem');
const StockItem = require('../models/StockItem');
const { analyzeJewelleryImage } = require('../utils/aiAnalyzer');

// POST /api/scans/upload
// Accepts multipart/form-data (field: "image") OR JSON { imageUrl, captureMode, zoomLevel, enhanced, rotation, hint }
const uploadAndAnalyzeScan = async (req, res, next) => {
  try {
    const { captureMode = 'Full Piece', zoomLevel = 2.0, enhanced = false, rotation = 0, imageUrl, hint = '' } =
      req.body;

    const resolvedImageUrl = req.file ? `/uploads/${req.file.filename}` : imageUrl;

    if (!resolvedImageUrl) {
      return res.status(400).json({
        success: false,
        message: 'Please upload a jewellery image file (field "image") or provide an imageUrl',
      });
    }

    const analysis = analyzeJewelleryImage({
      imageUrl: resolvedImageUrl,
      captureMode,
      hint: hint || (req.file ? req.file.originalname : ''),
    });

    const scan = await ScanRecord.create({
      user: req.user._id,
      imageUrl: resolvedImageUrl,
      originalFileName: req.file ? req.file.originalname : '',
      captureMode,
      zoomLevel: Number(zoomLevel) || 2.0,
      enhanced: enhanced === true || enhanced === 'true',
      rotation: Number(rotation) || 0,
      modelVersion: analysis.modelVersion,
      status: 'completed',
      progress: 100,
      stages: analysis.stages,
      result: analysis.result,
    });

    res.status(201).json({
      success: true,
      message: 'AI jewellery identification completed',
      scan,
    });
  } catch (error) {
    next(error);
  }
};

// POST /api/scans/analyze
const analyzeByUrl = async (req, res, next) => {
  try {
    const { imageUrl, captureMode = 'Full Piece', zoomLevel = 2.0, enhanced = false, rotation = 0, hint = '' } =
      req.body;

    if (!imageUrl) {
      return res.status(400).json({
        success: false,
        message: 'imageUrl is required',
      });
    }

    const analysis = analyzeJewelleryImage({ imageUrl, captureMode, hint });

    const scan = await ScanRecord.create({
      user: req.user._id,
      imageUrl,
      captureMode,
      zoomLevel: Number(zoomLevel) || 2.0,
      enhanced: Boolean(enhanced),
      rotation: Number(rotation) || 0,
      modelVersion: analysis.modelVersion,
      status: 'completed',
      progress: 100,
      stages: analysis.stages,
      result: analysis.result,
    });

    res.status(201).json({
      success: true,
      message: 'AI appraisal complete',
      scan,
    });
  } catch (error) {
    next(error);
  }
};

// GET /api/scans
const getScanHistory = async (req, res, next) => {
  try {
    const scans = await ScanRecord.find({ user: req.user._id })
      .sort({ createdAt: -1 })
      .limit(50);

    res.json({
      success: true,
      count: scans.length,
      scans,
    });
  } catch (error) {
    next(error);
  }
};

// GET /api/scans/:id
const getScanById = async (req, res, next) => {
  try {
    const scan = await ScanRecord.findOne({ _id: req.params.id, user: req.user._id });
    if (!scan) {
      return res.status(404).json({ success: false, message: 'Scan record not found' });
    }

    res.json({
      success: true,
      scan,
    });
  } catch (error) {
    next(error);
  }
};

// PATCH /api/scans/:id/cancel
const cancelScan = async (req, res, next) => {
  try {
    const scan = await ScanRecord.findOne({ _id: req.params.id, user: req.user._id });
    if (!scan) {
      return res.status(404).json({ success: false, message: 'Scan record not found' });
    }

    scan.status = 'cancelled';
    await scan.save();

    res.json({
      success: true,
      message: 'Scan analysis cancelled',
      scan,
    });
  } catch (error) {
    next(error);
  }
};

// POST /api/scans/:id/save-to-vault
const saveScanToVault = async (req, res, next) => {
  try {
    const scan = await ScanRecord.findOne({ _id: req.params.id, user: req.user._id });
    if (!scan) {
      return res.status(404).json({ success: false, message: 'Scan record not found' });
    }

    if (scan.status === 'cancelled') {
      return res.status(400).json({
        success: false,
        message: 'Cannot save a cancelled scan to the vault',
      });
    }

    const overrides = req.body || {};
    const result = scan.result || {};

    const item = await JewelleryItem.create({
      user: req.user._id,
      name: overrides.name || result.shortName || result.title || 'Appraised Jewellery Piece',
      title: overrides.title || result.title || '',
      category: overrides.category || result.category || 'ESTATE RING',
      era: overrides.era || result.era || '',
      sku: overrides.sku || '',
      metal: overrides.metal || result.metalCode || 'AU-750',
      metalPurity: overrides.metalPurity || result.metalPurity || '18K GOLD (AU-750)',
      weight: overrides.weight || result.weight || '',
      primaryStone: overrides.primaryStone || result.primaryStone || '',
      accentStones: overrides.accentStones || result.accentStones || '',
      hallmark: overrides.hallmark || result.hallmark || '',
      price:
        overrides.price !== undefined
          ? Number(overrides.price)
          : result.recommendedPrice || result.estimatedMin || 0,
      currency: overrides.currency || result.currency || '£',
      estimatedMin: overrides.estimatedMin || result.estimatedMin || 0,
      estimatedMax: overrides.estimatedMax || result.estimatedMax || 0,
      aiConfidence: overrides.aiConfidence || result.matchConfidence || 95,
      isVerified: true,
      imageUrl: scan.imageUrl,
      notes: overrides.notes || '',
      scanId: scan._id,
    });

    scan.savedToVault = true;
    scan.jewelleryItemId = item._id;
    await scan.save();

    // Optional: if stockItemId is provided (from "Restock via Scan"), increment its quantity
    let restockedStock = null;
    if (overrides.stockItemId) {
      const stockItem = await StockItem.findOne({
        _id: overrides.stockItemId,
        user: req.user._id,
      });
      if (stockItem) {
        stockItem.quantity += Math.max(1, parseInt(overrides.restockQuantity, 10) || 1);
        await stockItem.save();
        restockedStock = stockItem;
      }
    }

    res.status(201).json({
      success: true,
      message: 'Jewellery saved to Vault!',
      item,
      scanId: scan._id,
      ...(restockedStock ? { restockedStock } : {}),
    });
  } catch (error) {
    next(error);
  }
};

module.exports = {
  uploadAndAnalyzeScan,
  analyzeByUrl,
  getScanHistory,
  getScanById,
  cancelScan,
  saveScanToVault,
};
