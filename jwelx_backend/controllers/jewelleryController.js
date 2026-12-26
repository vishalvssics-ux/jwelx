const JewelleryItem = require('../models/JewelleryItem');
const { formatRelativeTime } = require('../utils/tokenUtils');

const getDayBucket = (date) => {
  const itemDate = new Date(date);
  const now = new Date();
  const startOfToday = new Date(now.getFullYear(), now.getMonth(), now.getDate());
  const startOfYesterday = new Date(startOfToday.getTime() - 86400000);

  if (itemDate >= startOfToday) return 'TODAY';
  if (itemDate >= startOfYesterday) return 'YESTERDAY';
  return 'EARLIER';
};

const formatJewelleryResponse = (item) => ({
  id: item._id,
  name: item.name,
  title: item.title || item.name,
  category: item.category,
  era: item.era,
  lotId: item.lotId,
  sku: item.sku,
  metal: item.metal,
  metalPurity: item.metalPurity,
  weight: item.weight,
  primaryStone: item.primaryStone,
  accentStones: item.accentStones,
  hallmark: item.hallmark,
  price: item.price,
  currency: item.currency || '£',
  formattedPrice: `${item.currency || '£'}${Number(item.price).toLocaleString()}`,
  estimatedMin: item.estimatedMin,
  estimatedMax: item.estimatedMax,
  aiConfidence: item.aiConfidence,
  verification: `${item.aiConfidence}%`,
  isVerified: item.isVerified,
  synced: item.synced,
  imageUrl: item.imageUrl,
  notes: item.notes,
  day: getDayBucket(item.createdAt),
  time: formatRelativeTime(item.createdAt),
  createdAt: item.createdAt,
  updatedAt: item.updatedAt,
});

// GET /api/jewellery
const getAllJewellery = async (req, res, next) => {
  try {
    const { q, metal, category, page = 1, limit = 20 } = req.query;
    const filter = { user: req.user._id };

    if (metal) {
      filter.metal = new RegExp(metal, 'i');
    }
    if (category) {
      filter.category = new RegExp(category, 'i');
    }
    if (q) {
      const regex = new RegExp(q.trim(), 'i');
      filter.$or = [
        { name: regex },
        { title: regex },
        { lotId: regex },
        { metal: regex },
        { hallmark: regex },
        { primaryStone: regex },
      ];
    }

    const pageNum = Math.max(1, parseInt(page, 10) || 1);
    const limitNum = Math.min(100, Math.max(1, parseInt(limit, 10) || 20));
    const skip = (pageNum - 1) * limitNum;

    const [items, total] = await Promise.all([
      JewelleryItem.find(filter).sort({ createdAt: -1 }).skip(skip).limit(limitNum),
      JewelleryItem.countDocuments(filter),
    ]);

    res.json({
      success: true,
      count: items.length,
      total,
      page: pageNum,
      pages: Math.ceil(total / limitNum),
      items: items.map(formatJewelleryResponse),
    });
  } catch (error) {
    next(error);
  }
};

// GET /api/jewellery/recent
const getRecentJewellery = async (req, res, next) => {
  try {
    const { q } = req.query;
    const filter = { user: req.user._id };

    if (q && q.trim()) {
      const regex = new RegExp(q.trim(), 'i');
      filter.$or = [
        { name: regex },
        { lotId: regex },
        { metal: regex },
        { hallmark: regex },
      ];
    }

    const items = await JewelleryItem.find(filter).sort({ createdAt: -1 }).limit(50);
    const sevenDaysAgo = new Date(Date.now() - 7 * 24 * 60 * 60 * 1000);
    const addedThisWeek = items.filter((item) => new Date(item.createdAt) >= sevenDaysAgo).length;

    const formatted = items.map(formatJewelleryResponse);
    const grouped = {
      TODAY: formatted.filter((i) => i.day === 'TODAY'),
      YESTERDAY: formatted.filter((i) => i.day === 'YESTERDAY'),
      EARLIER: formatted.filter((i) => i.day === 'EARLIER'),
    };

    res.json({
      success: true,
      addedThisWeek,
      addedThisWeekLabel: `${addedThisWeek} THIS WEEK`,
      total: formatted.length,
      items: formatted,
      grouped,
    });
  } catch (error) {
    next(error);
  }
};

// GET /api/jewellery/:id
const getJewelleryById = async (req, res, next) => {
  try {
    const item = await JewelleryItem.findOne({
      _id: req.params.id,
      user: req.user._id,
    });

    if (!item) {
      return res.status(404).json({
        success: false,
        message: 'Jewellery item not found in your vault',
      });
    }

    res.json({
      success: true,
      item: formatJewelleryResponse(item),
    });
  } catch (error) {
    next(error);
  }
};

// POST /api/jewellery
const createJewellery = async (req, res, next) => {
  try {
    const {
      name,
      title,
      category,
      era,
      lotId,
      sku,
      metal,
      metalPurity,
      weight,
      primaryStone,
      accentStones,
      hallmark,
      price,
      currency,
      estimatedMin,
      estimatedMax,
      aiConfidence,
      isVerified,
      notes,
      imageUrl,
    } = req.body;

    if (!name) {
      return res.status(400).json({
        success: false,
        message: 'Jewellery name is required',
      });
    }

    const resolvedImageUrl = req.file
      ? `/uploads/${req.file.filename}`
      : imageUrl || '';

    const item = await JewelleryItem.create({
      user: req.user._id,
      name,
      title: title || name,
      category,
      era,
      ...(lotId ? { lotId } : {}),
      sku,
      metal: metal || 'AU-750',
      metalPurity: metalPurity || '18K GOLD (AU-750)',
      weight,
      primaryStone,
      accentStones,
      hallmark,
      price: Number(price) || 0,
      currency: currency || '£',
      estimatedMin: Number(estimatedMin) || Number(price) || 0,
      estimatedMax: Number(estimatedMax) || Number(price) || 0,
      aiConfidence: aiConfidence !== undefined ? Number(aiConfidence) : 95,
      isVerified: isVerified !== undefined ? Boolean(isVerified) : true,
      notes,
      imageUrl: resolvedImageUrl,
    });

    res.status(201).json({
      success: true,
      message: 'Jewellery saved to Vault!',
      item: formatJewelleryResponse(item),
    });
  } catch (error) {
    next(error);
  }
};

// PUT /api/jewellery/:id
const updateJewellery = async (req, res, next) => {
  try {
    const item = await JewelleryItem.findOne({
      _id: req.params.id,
      user: req.user._id,
    });

    if (!item) {
      return res.status(404).json({
        success: false,
        message: 'Jewellery item not found',
      });
    }

    const allowedFields = [
      'name',
      'title',
      'category',
      'era',
      'lotId',
      'sku',
      'metal',
      'metalPurity',
      'weight',
      'primaryStone',
      'accentStones',
      'hallmark',
      'price',
      'currency',
      'estimatedMin',
      'estimatedMax',
      'aiConfidence',
      'isVerified',
      'notes',
      'imageUrl',
    ];

    for (const field of allowedFields) {
      if (req.body[field] !== undefined) {
        item[field] = req.body[field];
      }
    }

    if (req.file) {
      item.imageUrl = `/uploads/${req.file.filename}`;
    }

    await item.save();

    res.json({
      success: true,
      message: 'Jewellery item updated',
      item: formatJewelleryResponse(item),
    });
  } catch (error) {
    next(error);
  }
};

// DELETE /api/jewellery/:id
const deleteJewellery = async (req, res, next) => {
  try {
    const item = await JewelleryItem.findOneAndDelete({
      _id: req.params.id,
      user: req.user._id,
    });

    if (!item) {
      return res.status(404).json({
        success: false,
        message: 'Jewellery item not found',
      });
    }

    res.json({
      success: true,
      message: 'Jewellery item removed from Vault',
      deletedId: item._id,
    });
  } catch (error) {
    next(error);
  }
};

module.exports = {
  getAllJewellery,
  getRecentJewellery,
  getJewelleryById,
  createJewellery,
  updateJewellery,
  deleteJewellery,
};
