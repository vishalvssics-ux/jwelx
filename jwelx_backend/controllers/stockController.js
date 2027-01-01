const User = require('../models/User');
const StockItem = require('../models/StockItem');
const { formatRelativeTime } = require('../utils/tokenUtils');

const getStockVisibilityQuery = async (userId) => {
  const admins = await User.find({ role: 'admin' }).select('_id');
  const ownerIds = [userId, ...admins.map((a) => a._id)];
  return { user: { $in: ownerIds } };
};

const formatStockResponse = (item) => ({
  id: item._id,
  name: item.name,
  sku: item.sku,
  category: item.category,
  metal: item.metal,
  metalCode: item.metalCode,
  quantity: item.quantity,
  minimum: item.minimum,
  status: item.status,
  lastSoldAt: item.lastSoldAt,
  lastSold: `Last sold ${formatRelativeTime(item.lastSoldAt).toLowerCase()}`,
  imageUrl: item.imageUrl,
  iconName: item.iconName,
  createdAt: item.createdAt,
  updatedAt: item.updatedAt,
});

// GET /api/stock
const getAllStock = async (req, res, next) => {
  try {
    const { filter, status, metal, q } = req.query;
    const query = await getStockVisibilityQuery(req.user._id);

    if (filter === 'critical' || status === 'Critical') {
      query.status = 'Critical';
    } else if (filter === 'low' || status === 'Low') {
      query.status = 'Low';
    } else if (filter === 'gold18k') {
      query.$or = [{ sku: /750/i }, { metalCode: /750/i }, { metal: /18k/i }];
    }

    if (metal) {
      query.$or = [{ metal: new RegExp(metal, 'i') }, { metalCode: new RegExp(metal, 'i') }];
    }

    if (q && q.trim()) {
      const regex = new RegExp(q.trim(), 'i');
      query.$and = [
        {
          $or: [{ name: regex }, { sku: regex }, { category: regex }, { metal: regex }],
        },
      ];
    }

    const items = await StockItem.find(query).sort({ quantity: 1, updatedAt: -1 });

    res.json({
      success: true,
      count: items.length,
      items: items.map(formatStockResponse),
    });
  } catch (error) {
    next(error);
  }
};

// GET /api/stock/low
const getLowStock = async (req, res, next) => {
  try {
    const { filter = 'all' } = req.query;
    const visibilityQuery = await getStockVisibilityQuery(req.user._id);

    const allAlerts = await StockItem.find({
      ...visibilityQuery,
      status: { $in: ['Critical', 'Low'] },
    }).sort({ quantity: 1 });

    const criticalCount = allAlerts.filter((i) => i.status === 'Critical').length;
    const gold18kCount = allAlerts.filter(
      (i) => i.sku.includes('750') || (i.metalCode && i.metalCode.includes('750'))
    ).length;

    let filtered = allAlerts;
    if (filter === 'critical') {
      filtered = allAlerts.filter((i) => i.status === 'Critical');
    } else if (filter === 'gold18k') {
      filtered = allAlerts.filter(
        (i) => i.sku.includes('750') || (i.metalCode && i.metalCode.includes('750'))
      );
    }

    res.json({
      success: true,
      summary: {
        totalAlerts: allAlerts.length,
        alertsLabel: `${allAlerts.length} ALERTS`,
        criticalCount,
        lowCount: allAlerts.length - criticalCount,
        gold18kCount,
      },
      items: filtered.map(formatStockResponse),
    });
  } catch (error) {
    next(error);
  }
};

// GET /api/stock/:id
const getStockById = async (req, res, next) => {
  try {
    const visibilityQuery = await getStockVisibilityQuery(req.user._id);
    const item = await StockItem.findOne({ _id: req.params.id, ...visibilityQuery });
    if (!item) {
      return res.status(404).json({ success: false, message: 'Stock item not found' });
    }
    res.json({ success: true, item: formatStockResponse(item) });
  } catch (error) {
    next(error);
  }
};

const inferMetalFromInput = (sku = '', metal = '', metalCode = '') => {
  if (metalCode && metal) {
    return { metal, metalCode: metalCode.toUpperCase() };
  }
  const combined = `${sku} ${metal} ${metalCode}`.toUpperCase();
  if (combined.includes('950') || combined.includes('PT') || combined.includes('PLATINUM')) {
    return { metal: metal || 'Platinum', metalCode: (metalCode || 'PT-950').toUpperCase() };
  }
  if (combined.includes('925') || combined.includes('AG') || combined.includes('SILVER')) {
    return { metal: metal || 'Sterling Silver', metalCode: (metalCode || 'AG-925').toUpperCase() };
  }
  if (combined.includes('585') || combined.includes('14K')) {
    return { metal: metal || '14k Gold', metalCode: (metalCode || 'AU-585').toUpperCase() };
  }
  return { metal: metal || '18k Gold', metalCode: (metalCode || 'AU-750').toUpperCase() };
};

// POST /api/stock
const createStockItem = async (req, res, next) => {
  try {
    const { name, sku, category, metal, metalCode, quantity, minimum, imageUrl, iconName } =
      req.body;

    if (!name || !sku) {
      return res.status(400).json({
        success: false,
        message: 'Name and SKU are required',
      });
    }

    const inferred = inferMetalFromInput(sku, metal, metalCode);

    const item = await StockItem.create({
      user: req.user._id,
      name,
      sku: sku.trim().toUpperCase(),
      category: category || 'Rings',
      metal: inferred.metal,
      metalCode: inferred.metalCode,
      quantity: quantity !== undefined ? Number(quantity) : 1,
      minimum: minimum !== undefined ? Number(minimum) : 5,
      imageUrl: imageUrl || '',
      iconName: iconName || 'diamond',
    });

    res.status(201).json({
      success: true,
      message: 'Stock SKU created',
      item: formatStockResponse(item),
    });
  } catch (error) {
    next(error);
  }
};

// PUT /api/stock/:id
const updateStockItem = async (req, res, next) => {
  try {
    const visibilityQuery = await getStockVisibilityQuery(req.user._id);
    const item = await StockItem.findOne({ _id: req.params.id, ...visibilityQuery });
    if (!item) {
      return res.status(404).json({ success: false, message: 'Stock item not found' });
    }

    const fields = ['name', 'sku', 'category', 'metal', 'metalCode', 'quantity', 'minimum', 'imageUrl', 'iconName'];
    for (const field of fields) {
      if (req.body[field] !== undefined) {
        item[field] = req.body[field];
      }
    }

    await item.save();

    res.json({
      success: true,
      message: 'Stock item updated',
      item: formatStockResponse(item),
    });
  } catch (error) {
    next(error);
  }
};

// PATCH /api/stock/:id/restock
const restockItem = async (req, res, next) => {
  try {
    const amount = Math.max(1, parseInt(req.body.quantity, 10) || 1);
    const visibilityQuery = await getStockVisibilityQuery(req.user._id);
    const item = await StockItem.findOne({ _id: req.params.id, ...visibilityQuery });

    if (!item) {
      return res.status(404).json({ success: false, message: 'Stock item not found' });
    }

    item.quantity += amount;
    await item.save();

    res.json({
      success: true,
      message: `Restocked ${item.name} by +${amount} (now ${item.quantity} in stock)`,
      item: formatStockResponse(item),
    });
  } catch (error) {
    next(error);
  }
};

// PATCH /api/stock/:id/sell
const recordSale = async (req, res, next) => {
  try {
    const amount = Math.max(1, parseInt(req.body.quantity, 10) || 1);
    const visibilityQuery = await getStockVisibilityQuery(req.user._id);
    const item = await StockItem.findOne({ _id: req.params.id, ...visibilityQuery });

    if (!item) {
      return res.status(404).json({ success: false, message: 'Stock item not found' });
    }

    item.quantity = Math.max(0, item.quantity - amount);
    item.lastSoldAt = new Date();
    await item.save();

    res.json({
      success: true,
      message: `Sale recorded for ${item.name} (${item.quantity} remaining)`,
      item: formatStockResponse(item),
    });
  } catch (error) {
    next(error);
  }
};

// DELETE /api/stock/:id
const deleteStockItem = async (req, res, next) => {
  try {
    const visibilityQuery = await getStockVisibilityQuery(req.user._id);
    const item = await StockItem.findOneAndDelete({ _id: req.params.id, ...visibilityQuery });
    if (!item) {
      return res.status(404).json({ success: false, message: 'Stock item not found' });
    }

    res.json({
      success: true,
      message: 'Stock item deleted',
      deletedId: item._id,
    });
  } catch (error) {
    next(error);
  }
};

module.exports = {
  getAllStock,
  getLowStock,
  getStockById,
  createStockItem,
  updateStockItem,
  restockItem,
  recordSale,
  deleteStockItem,
};
