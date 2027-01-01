const JewelleryItem = require('../models/JewelleryItem');
const StockItem = require('../models/StockItem');
const User = require('../models/User');
const { formatRelativeTime } = require('../utils/tokenUtils');

// GET /api/dashboard
const getDashboard = async (req, res, next) => {
  try {
    const userId = req.user._id;
    const sevenDaysAgo = new Date(Date.now() - 7 * 24 * 60 * 60 * 1000);
    const admins = await User.find({ role: 'admin' }).select('_id');
    const stockOwnerIds = [userId, ...admins.map((a) => a._id)];

    const [items, lowStockItems] = await Promise.all([
      JewelleryItem.find({ user: userId }).sort({ createdAt: -1 }),
      StockItem.find({
        user: { $in: stockOwnerIds },
        status: { $in: ['Critical', 'Low'] },
      }),
    ]);

    const totalPieces = items.length;
    const addedThisWeek = items.filter((item) => new Date(item.createdAt) >= sevenDaysAgo).length;
    const totalValuation = items.reduce((sum, item) => sum + (Number(item.price) || 0), 0);
    const verifiedCount = items.filter((item) => item.isVerified).length;
    const verifiedPercentage =
      totalPieces > 0 ? Math.round((verifiedCount / totalPieces) * 100) : 0;

    const criticalAlerts = lowStockItems.filter((s) => s.status === 'Critical').length;

    const recentlyAdded = items.slice(0, 5).map((item) => ({
      id: item._id,
      name: item.name,
      title: item.title || item.name,
      category: item.category,
      era: item.era,
      lotId: item.lotId,
      metal: item.metal,
      metalPurity: item.metalPurity,
      weight: item.weight,
      primaryStone: item.primaryStone,
      accentStones: item.accentStones,
      hallmark: item.hallmark,
      details: [item.metal, item.weight].filter(Boolean).join(' · '),
      price: item.price,
      estimatedMin: item.estimatedMin,
      estimatedMax: item.estimatedMax,
      currency: item.currency || '£',
      formattedPrice: `${item.currency || '£'}${Number(item.price).toLocaleString()}`,
      aiConfidence: item.aiConfidence,
      matchLabel: `${item.aiConfidence}% AI match`,
      isVerified: item.isVerified,
      imageUrl: item.imageUrl,
      relativeTime: formatRelativeTime(item.createdAt),
      createdAt: item.createdAt,
    }));

    res.json({
      success: true,
      dealer: {
        fullName: req.user.fullName,
        initials: req.user.initials,
        businessName: req.user.businessName,
        vaultCode: req.user.vaultCode,
        headerSubtitle: `${req.user.businessName.toUpperCase()} · ${req.user.vaultCode}`,
      },
      stats: {
        totalPieces,
        addedThisWeek,
        addedThisWeekLabel: `+${addedThisWeek} this week`,
        vaultValuation: totalValuation,
        currency: '£',
        formattedVaultValuation: `£${totalValuation.toLocaleString()}`,
        verifiedPercentage,
        verifiedLabel: `${verifiedPercentage}% verified`,
      },
      lowStockSummary: {
        totalAlerts: lowStockItems.length,
        criticalCount: criticalAlerts,
        lowCount: lowStockItems.length - criticalAlerts,
        subtitle: `${lowStockItems.length} categories below threshold`,
      },
      recentlyAdded,
    });
  } catch (error) {
    next(error);
  }
};

module.exports = { getDashboard };
