const User = require('../models/User');
const StockItem = require('../models/StockItem');
const ScanRecord = require('../models/ScanRecord');
const JewelleryItem = require('../models/JewelleryItem');
const SupportTicket = require('../models/SupportTicket');
const { generateToken, formatRelativeTime } = require('../utils/tokenUtils');

const formatCurrency = (amount, currency = '£') => {
  const num = Number(amount) || 0;
  return `${currency}${num.toLocaleString('en-GB')}`;
};

const formatDealer = (user) => {
  if (!user) return null;
  return {
    id: user._id,
    fullName: user.fullName || 'Dealer',
    businessName: user.businessName || '',
    email: user.email || '',
    vaultCode: user.vaultCode || 'CL-0000',
  };
};

// ==================== ADMIN AUTH ====================

// @desc    Admin login
// @route   POST /api/admin/auth/login
// @access  Public
const adminLogin = async (req, res, next) => {
  try {
    const { email, password } = req.body;

    if (!email || !password) {
      return res.status(400).json({
        success: false,
        message: 'Email and password are required',
      });
    }

    const user = await User.findOne({ email: email.toLowerCase().trim() }).select(
      '+password'
    );

    if (!user || !(await user.comparePassword(password))) {
      return res.status(401).json({
        success: false,
        message: 'Invalid email or password',
      });
    }

    if (user.role !== 'admin') {
      return res.status(403).json({
        success: false,
        message: 'This account does not have admin dashboard access',
      });
    }

    user.lastLoginAt = new Date();
    await user.save({ validateBeforeSave: false });

    const token = generateToken(user._id, user.tokenVersion);

    res.json({
      success: true,
      message: 'Admin sign-in successful',
      token,
      user: user.toSafeProfile(),
    });
  } catch (error) {
    next(error);
  }
};

// @desc    Current authenticated admin
// @route   GET /api/admin/auth/me
// @access  Admin
const getAdminMe = async (req, res) => {
  res.json({
    success: true,
    user: req.user.toSafeProfile(),
  });
};

// ==================== ADMIN OVERVIEW ====================

// @desc    Aggregated overview metrics for admin dashboard
// @route   GET /api/admin/overview
// @access  Admin
const getOverview = async (req, res, next) => {
  try {
    const [
      totalDealers,
      verifiedDealers,
      allStock,
      allScans,
      allJewellery,
      openTickets,
      totalTickets,
    ] = await Promise.all([
      User.countDocuments({ role: { $ne: 'admin' } }),
      User.countDocuments({ role: { $ne: 'admin' }, isEmailVerified: true }),
      StockItem.find().populate('user', 'fullName businessName email vaultCode').sort({ quantity: 1, updatedAt: -1 }),
      ScanRecord.find().populate('user', 'fullName businessName email vaultCode').sort({ createdAt: -1 }),
      JewelleryItem.find().sort({ createdAt: -1 }),
      SupportTicket.countDocuments({ status: 'open' }),
      SupportTicket.countDocuments(),
    ]);

    const criticalStock = allStock.filter((s) => s.status === 'Critical');
    const lowStock = allStock.filter((s) => s.status === 'Low');
    const inStock = allStock.filter((s) => s.status === 'In Stock');

    const completedScans = allScans.filter((s) => s.status === 'completed');
    const savedScans = allScans.filter((s) => s.savedToVault);
    const failedScans = allScans.filter((s) => s.status === 'failed');
    const cancelledScans = allScans.filter((s) => s.status === 'cancelled');

    const avgConfidence =
      completedScans.length > 0
        ? Math.round(
            completedScans.reduce(
              (acc, s) => acc + (Number(s.result?.matchConfidence) || 0),
              0
            ) / completedScans.length
          )
        : 0;

    const totalVaultValuation = allJewellery.reduce(
      (acc, item) => acc + (Number(item.price) || 0),
      0
    );

    // 7-day scan activity trend
    const scanTrend = [];
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    for (let i = 6; i >= 0; i--) {
      const start = new Date(today);
      start.setDate(today.getDate() - i);
      const end = new Date(start);
      end.setDate(start.getDate() + 1);

      const count = allScans.filter((s) => {
        const d = new Date(s.createdAt);
        return d >= start && d < end;
      }).length;

      scanTrend.push({
        date: start.toISOString().slice(0, 10),
        label: start.toLocaleDateString('en-GB', { weekday: 'short' }),
        count,
      });
    }

    // Metal breakdown across stock items
    const metalMap = {};
    for (const item of allStock) {
      const key = item.metal || 'Other';
      metalMap[key] = (metalMap[key] || 0) + 1;
    }
    const metalBreakdown = Object.entries(metalMap)
      .map(([metal, count]) => ({ metal, count }))
      .sort((a, b) => b.count - a.count);

    // Recent critical / low stock alerts (top 5)
    const alertPreview = [...criticalStock, ...lowStock].slice(0, 5).map((item) => ({
      id: item._id,
      name: item.name,
      sku: item.sku,
      metal: item.metal,
      metalCode: item.metalCode,
      quantity: item.quantity,
      minimum: item.minimum,
      status: item.status,
      dealer: formatDealer(item.user),
      lastSold: formatRelativeTime(item.lastSoldAt || item.updatedAt),
    }));

    // Recent scans (top 5)
    const recentScans = allScans.slice(0, 5).map((scan) => ({
      id: scan._id,
      imageUrl: scan.imageUrl,
      title: scan.result?.title || scan.result?.shortName || 'Untitled Scan',
      captureMode: scan.captureMode,
      status: scan.status,
      matchConfidence: scan.result?.matchConfidence || 0,
      estimatedRangeDisplay: scan.result?.estimatedRangeDisplay || '',
      savedToVault: scan.savedToVault,
      dealer: formatDealer(scan.user),
      createdAt: scan.createdAt,
      relativeTime: formatRelativeTime(scan.createdAt),
    }));

    res.json({
      success: true,
      kpis: {
        totalDealers,
        verifiedDealers,
        totalPieces: allJewellery.length,
        totalVaultValuation,
        formattedVaultValuation: formatCurrency(totalVaultValuation),
        totalStockSkus: allStock.length,
        lowStockAlerts: criticalStock.length + lowStock.length,
        criticalStockCount: criticalStock.length,
        lowStockCount: lowStock.length,
        inStockCount: inStock.length,
        totalScans: allScans.length,
        completedScans: completedScans.length,
        savedScans: savedScans.length,
        failedScans: failedScans.length,
        cancelledScans: cancelledScans.length,
        avgConfidence,
        openTickets,
        totalTickets,
      },
      scanTrend,
      metalBreakdown,
      alertPreview,
      recentScans,
    });
  } catch (error) {
    next(error);
  }
};

// ==================== LOW STOCK MANAGEMENT ====================

// @desc    List stock items across all dealers
// @route   GET /api/admin/stock
// @access  Admin
const listStock = async (req, res, next) => {
  try {
    const { status = 'all', metal = '', q = '' } = req.query;
    const filter = {};

    if (status === 'low_only') {
      filter.status = { $in: ['Critical', 'Low'] };
    } else if (['Critical', 'Low', 'In Stock'].includes(status)) {
      filter.status = status;
    }

    if (metal && metal !== 'all') {
      filter.metal = new RegExp(`^${metal.trim()}$`, 'i');
    }

    if (q && q.trim()) {
      const regex = new RegExp(q.trim(), 'i');
      filter.$or = [
        { name: regex },
        { sku: regex },
        { category: regex },
        { metal: regex },
        { metalCode: regex },
      ];
    }

    const [items, allForSummary] = await Promise.all([
      StockItem.find(filter)
        .populate('user', 'fullName businessName email vaultCode')
        .sort({ quantity: 1, updatedAt: -1 }),
      StockItem.find(),
    ]);

    const summary = {
      total: allForSummary.length,
      alerts: allForSummary.filter((s) => s.status === 'Critical' || s.status === 'Low').length,
      critical: allForSummary.filter((s) => s.status === 'Critical').length,
      low: allForSummary.filter((s) => s.status === 'Low').length,
      inStock: allForSummary.filter((s) => s.status === 'In Stock').length,
    };

    res.json({
      success: true,
      summary,
      items: items.map((item) => ({
        id: item._id,
        name: item.name,
        sku: item.sku,
        category: item.category,
        metal: item.metal,
        metalCode: item.metalCode,
        quantity: item.quantity,
        minimum: item.minimum,
        status: item.status,
        iconName: item.iconName,
        imageUrl: item.imageUrl,
        dealer: formatDealer(item.user),
        lastSoldAt: item.lastSoldAt,
        lastSold: formatRelativeTime(item.lastSoldAt || item.updatedAt),
        updatedAt: item.updatedAt,
      })),
    });
  } catch (error) {
    next(error);
  }
};

// @desc    Create a stock item from admin dashboard
// @route   POST /api/admin/stock
// @access  Admin
const createStock = async (req, res, next) => {
  try {
    const {
      userId,
      name,
      sku,
      category = 'Rings',
      metal = '18k Gold',
      metalCode = 'AU-750',
      quantity = 1,
      minimum = 5,
    } = req.body;

    if (!name || !sku) {
      return res.status(400).json({
        success: false,
        message: 'Name and SKU are required',
      });
    }

    let ownerId = userId;
    if (!ownerId) {
      // Admin-created SKUs default to the admin account so they are visible across dealers
      ownerId = req.user._id;
    }

    const item = await StockItem.create({
      user: ownerId,
      name: name.trim(),
      sku: sku.trim().toUpperCase(),
      category: category.trim(),
      metal: metal.trim(),
      metalCode: metalCode.trim().toUpperCase(),
      quantity: Math.max(0, Number(quantity) || 0),
      minimum: Math.max(1, Number(minimum) || 5),
    });

    const populated = await StockItem.findById(item._id).populate(
      'user',
      'fullName businessName email vaultCode'
    );

    res.status(201).json({
      success: true,
      message: 'Stock SKU created',
      item: {
        id: populated._id,
        name: populated.name,
        sku: populated.sku,
        category: populated.category,
        metal: populated.metal,
        metalCode: populated.metalCode,
        quantity: populated.quantity,
        minimum: populated.minimum,
        status: populated.status,
        dealer: formatDealer(populated.user),
        lastSold: formatRelativeTime(populated.lastSoldAt || populated.updatedAt),
        updatedAt: populated.updatedAt,
      },
    });
  } catch (error) {
    if (error.code === 11000) {
      return res.status(409).json({
        success: false,
        message: 'A stock item with this SKU already exists for that dealer',
      });
    }
    next(error);
  }
};

// @desc    Update a stock item
// @route   PUT /api/admin/stock/:id
// @access  Admin
const updateStock = async (req, res, next) => {
  try {
    const item = await StockItem.findById(req.params.id);
    if (!item) {
      return res.status(404).json({
        success: false,
        message: 'Stock item not found',
      });
    }

    const { name, sku, category, metal, metalCode, quantity, minimum } = req.body;
    if (name !== undefined) item.name = name.trim();
    if (sku !== undefined) item.sku = sku.trim().toUpperCase();
    if (category !== undefined) item.category = category.trim();
    if (metal !== undefined) item.metal = metal.trim();
    if (metalCode !== undefined) item.metalCode = metalCode.trim().toUpperCase();
    if (quantity !== undefined) item.quantity = Math.max(0, Number(quantity) || 0);
    if (minimum !== undefined) item.minimum = Math.max(1, Number(minimum) || 1);

    await item.save();

    const populated = await StockItem.findById(item._id).populate(
      'user',
      'fullName businessName email vaultCode'
    );

    res.json({
      success: true,
      message: 'Stock item updated',
      item: {
        id: populated._id,
        name: populated.name,
        sku: populated.sku,
        category: populated.category,
        metal: populated.metal,
        metalCode: populated.metalCode,
        quantity: populated.quantity,
        minimum: populated.minimum,
        status: populated.status,
        dealer: formatDealer(populated.user),
        lastSold: formatRelativeTime(populated.lastSoldAt || populated.updatedAt),
        updatedAt: populated.updatedAt,
      },
    });
  } catch (error) {
    next(error);
  }
};

// @desc    Restock a stock item by quantity
// @route   PATCH /api/admin/stock/:id/restock
// @access  Admin
const restockStock = async (req, res, next) => {
  try {
    const item = await StockItem.findById(req.params.id);
    if (!item) {
      return res.status(404).json({
        success: false,
        message: 'Stock item not found',
      });
    }

    const delta = Number(req.body.quantity);
    const amount = Number.isFinite(delta) ? delta : 1;
    item.quantity = Math.max(0, item.quantity + amount);
    if (amount < 0) {
      item.lastSoldAt = new Date();
    }
    await item.save();

    const populated = await StockItem.findById(item._id).populate(
      'user',
      'fullName businessName email vaultCode'
    );

    res.json({
      success: true,
      message:
        amount >= 0
          ? `Restocked +${amount} units (${populated.quantity} left)`
          : `Adjusted ${amount} units (${populated.quantity} left)`,
      item: {
        id: populated._id,
        name: populated.name,
        sku: populated.sku,
        category: populated.category,
        metal: populated.metal,
        metalCode: populated.metalCode,
        quantity: populated.quantity,
        minimum: populated.minimum,
        status: populated.status,
        dealer: formatDealer(populated.user),
        lastSold: formatRelativeTime(populated.lastSoldAt || populated.updatedAt),
        updatedAt: populated.updatedAt,
      },
    });
  } catch (error) {
    next(error);
  }
};

// @desc    Delete a stock item
// @route   DELETE /api/admin/stock/:id
// @access  Admin
const deleteStock = async (req, res, next) => {
  try {
    const item = await StockItem.findByIdAndDelete(req.params.id);
    if (!item) {
      return res.status(404).json({
        success: false,
        message: 'Stock item not found',
      });
    }

    res.json({
      success: true,
      message: 'Stock item deleted',
    });
  } catch (error) {
    next(error);
  }
};

// ==================== SCANNINGS MANAGEMENT ====================

// @desc    List all AI scans across all dealers
// @route   GET /api/admin/scans
// @access  Admin
const listScans = async (req, res, next) => {
  try {
    const { status = 'all', captureMode = 'all', saved = 'all', q = '' } = req.query;
    const filter = {};

    if (status && status !== 'all') {
      filter.status = status;
    }

    if (captureMode && captureMode !== 'all') {
      filter.captureMode = captureMode;
    }

    if (saved === 'true') {
      filter.savedToVault = true;
    } else if (saved === 'false') {
      filter.savedToVault = false;
    }

    if (q && q.trim()) {
      const regex = new RegExp(q.trim(), 'i');
      filter.$or = [
        { 'result.title': regex },
        { 'result.shortName': regex },
        { 'result.metalPurity': regex },
        { 'result.primaryStone': regex },
        { 'result.hallmark': regex },
        { 'result.category': regex },
      ];
    }

    const [scans, allForSummary] = await Promise.all([
      ScanRecord.find(filter)
        .populate('user', 'fullName businessName email vaultCode')
        .sort({ createdAt: -1 }),
      ScanRecord.find(),
    ]);

    const summary = {
      total: allForSummary.length,
      completed: allForSummary.filter((s) => s.status === 'completed').length,
      processing: allForSummary.filter((s) => s.status === 'processing').length,
      cancelled: allForSummary.filter((s) => s.status === 'cancelled').length,
      failed: allForSummary.filter((s) => s.status === 'failed').length,
      savedToVault: allForSummary.filter((s) => s.savedToVault).length,
    };

    res.json({
      success: true,
      summary,
      items: scans.map((scan) => ({
        id: scan._id,
        imageUrl: scan.imageUrl,
        captureMode: scan.captureMode,
        zoomLevel: scan.zoomLevel,
        enhanced: scan.enhanced,
        modelVersion: scan.modelVersion,
        status: scan.status,
        progress: scan.progress,
        savedToVault: scan.savedToVault,
        result: scan.result,
        stages: scan.stages,
        dealer: formatDealer(scan.user),
        createdAt: scan.createdAt,
        relativeTime: formatRelativeTime(scan.createdAt),
      })),
    });
  } catch (error) {
    next(error);
  }
};

// @desc    Update a scan record status or appraisal data
// @route   PATCH /api/admin/scans/:id
// @access  Admin
const updateScan = async (req, res, next) => {
  try {
    const scan = await ScanRecord.findById(req.params.id);
    if (!scan) {
      return res.status(404).json({
        success: false,
        message: 'Scan record not found',
      });
    }

    const { status, result } = req.body;
    if (status && ['processing', 'completed', 'cancelled', 'failed'].includes(status)) {
      scan.status = status;
    }

    if (result && typeof result === 'object') {
      const allowedFields = [
        'title',
        'shortName',
        'category',
        'era',
        'metalCode',
        'metalPurity',
        'primaryStone',
        'accentStones',
        'hallmark',
        'weight',
        'estimatedMin',
        'estimatedMax',
        'recommendedPrice',
        'estimatedRangeDisplay',
        'matchConfidence',
      ];
      for (const field of allowedFields) {
        if (result[field] !== undefined) {
          scan.result[field] = result[field];
        }
      }
      if (
        result.estimatedMin !== undefined &&
        result.estimatedMax !== undefined &&
        result.estimatedRangeDisplay === undefined
      ) {
        const currency = scan.result.currency || '£';
        scan.result.estimatedRangeDisplay = `Est. ${formatCurrency(
          result.estimatedMin,
          currency
        )} – ${formatCurrency(result.estimatedMax, currency)}`;
      }
    }

    await scan.save();

    const populated = await ScanRecord.findById(scan._id).populate(
      'user',
      'fullName businessName email vaultCode'
    );

    res.json({
      success: true,
      message: 'Scan record updated',
      item: {
        id: populated._id,
        imageUrl: populated.imageUrl,
        captureMode: populated.captureMode,
        zoomLevel: populated.zoomLevel,
        enhanced: populated.enhanced,
        modelVersion: populated.modelVersion,
        status: populated.status,
        progress: populated.progress,
        savedToVault: populated.savedToVault,
        result: populated.result,
        stages: populated.stages,
        dealer: formatDealer(populated.user),
        createdAt: populated.createdAt,
        relativeTime: formatRelativeTime(populated.createdAt),
      },
    });
  } catch (error) {
    next(error);
  }
};

// @desc    Delete a scan record
// @route   DELETE /api/admin/scans/:id
// @access  Admin
const deleteScan = async (req, res, next) => {
  try {
    const scan = await ScanRecord.findByIdAndDelete(req.params.id);
    if (!scan) {
      return res.status(404).json({
        success: false,
        message: 'Scan record not found',
      });
    }

    res.json({
      success: true,
      message: 'Scan record deleted',
    });
  } catch (error) {
    next(error);
  }
};

// ==================== DEALERS & SUPPORT ====================

// @desc    List dealers with inventory & scan counts
// @route   GET /api/admin/users
// @access  Admin
const listUsers = async (req, res, next) => {
  try {
    const users = await User.find().sort({ createdAt: -1 });
    const [jewelleryCounts, scanCounts, stockCounts] = await Promise.all([
      JewelleryItem.aggregate([{ $group: { _id: '$user', count: { $sum: 1 }, value: { $sum: '$price' } } }]),
      ScanRecord.aggregate([{ $group: { _id: '$user', count: { $sum: 1 } } }]),
      StockItem.aggregate([{ $group: { _id: '$user', count: { $sum: 1 } } }]),
    ]);

    const jMap = Object.fromEntries(jewelleryCounts.map((x) => [String(x._id), x]));
    const sMap = Object.fromEntries(scanCounts.map((x) => [String(x._id), x.count]));
    const stMap = Object.fromEntries(stockCounts.map((x) => [String(x._id), x.count]));

    res.json({
      success: true,
      items: users.map((u) => ({
        ...u.toSafeProfile(),
        piecesCount: jMap[String(u._id)]?.count || 0,
        vaultValue: jMap[String(u._id)]?.value || 0,
        formattedVaultValue: formatCurrency(jMap[String(u._id)]?.value || 0),
        scansCount: sMap[String(u._id)] || 0,
        stockSkusCount: stMap[String(u._id)] || 0,
      })),
    });
  } catch (error) {
    next(error);
  }
};

// @desc    List support tickets
// @route   GET /api/admin/support
// @access  Admin
const listSupportTickets = async (req, res, next) => {
  try {
    const tickets = await SupportTicket.find().sort({ createdAt: -1 });
    res.json({
      success: true,
      items: tickets.map((t) => ({
        id: t._id,
        email: t.email,
        subject: t.subject,
        message: t.message,
        status: t.status,
        createdAt: t.createdAt,
        relativeTime: formatRelativeTime(t.createdAt),
      })),
    });
  } catch (error) {
    next(error);
  }
};

// @desc    Update support ticket status
// @route   PATCH /api/admin/support/:id
// @access  Admin
const updateSupportTicket = async (req, res, next) => {
  try {
    const { status } = req.body;
    if (!['open', 'in_progress', 'resolved'].includes(status)) {
      return res.status(400).json({
        success: false,
        message: 'Invalid ticket status',
      });
    }

    const ticket = await SupportTicket.findByIdAndUpdate(
      req.params.id,
      { status },
      { new: true }
    );

    if (!ticket) {
      return res.status(404).json({
        success: false,
        message: 'Support ticket not found',
      });
    }

    res.json({
      success: true,
      message: 'Support ticket updated',
      item: {
        id: ticket._id,
        email: ticket.email,
        subject: ticket.subject,
        message: ticket.message,
        status: ticket.status,
        createdAt: ticket.createdAt,
        relativeTime: formatRelativeTime(ticket.createdAt),
      },
    });
  } catch (error) {
    next(error);
  }
};

module.exports = {
  adminLogin,
  getAdminMe,
  getOverview,
  listStock,
  createStock,
  updateStock,
  restockStock,
  deleteStock,
  listScans,
  updateScan,
  deleteScan,
  listUsers,
  listSupportTickets,
  updateSupportTicket,
};
