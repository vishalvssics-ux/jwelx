require('dotenv').config();
const mongoose = require('mongoose');
const connectDB = require('./config/db');
const User = require('./models/User');
const JewelleryItem = require('./models/JewelleryItem');
const StockItem = require('./models/StockItem');

const seedData = async () => {
  try {
    await connectDB();

    const demoEmail = 'elena@vance-estate.co.uk';
    let user = await User.findOne({ email: demoEmail });

    if (user) {
      await Promise.all([
        JewelleryItem.deleteMany({ user: user._id }),
        StockItem.deleteMany({ user: user._id }),
      ]);
    } else {
      user = await User.create({
        fullName: 'Elena Vance',
        businessName: 'Vance Estate & Fine Jewellery',
        email: demoEmail,
        password: 'Password123',
        phone: '+44 20 7946 0821',
        vaultCode: 'CL-0482',
        isEmailVerified: true,
        biometricEnabled: true,
      });
    }

    const now = Date.now();
    await JewelleryItem.insertMany([
      {
        user: user._id,
        name: 'Ceylon Sapphire Ring',
        title: '18k Ceylon Sapphire & Diamond Cluster',
        category: 'ESTATE RING',
        era: 'c. 1965',
        lotId: 'LOT-4091',
        metal: 'AU-750',
        metalPurity: '18K GOLD (AU-750)',
        weight: '2.10 CT',
        primaryStone: 'SAPPHIRE · 1.60 CT',
        accentStones: '12 DIAMONDS · 0.50 CT',
        hallmark: 'LONDON · 1965',
        price: 4850,
        estimatedMin: 4600,
        estimatedMax: 5100,
        currency: '£',
        aiConfidence: 98,
        isVerified: true,
        createdAt: new Date(now - 14 * 60 * 1000), // 14m ago
      },
      {
        user: user._id,
        name: 'Art Deco Emerald Pendant',
        title: 'Platinum Art Deco Emerald Pendant',
        category: 'PENDANT',
        era: 'c. 1928',
        lotId: 'LOT-4090',
        metal: 'PT-950',
        metalPurity: 'PLATINUM (PT-950)',
        weight: '1.65 CT',
        primaryStone: 'EMERALD · 1.35 CT',
        accentStones: '8 DIAMONDS · 0.30 CT',
        hallmark: 'BIRMINGHAM · 1928',
        price: 6200,
        estimatedMin: 5900,
        estimatedMax: 6500,
        currency: '£',
        aiConfidence: 95,
        isVerified: true,
        createdAt: new Date(now - 2 * 60 * 60 * 1000), // 2h ago
      },
      {
        user: user._id,
        name: 'Victorian Hinged Bangle',
        title: 'Victorian 18k Hinged Bangle',
        category: 'BANGLE',
        era: 'c. 1892',
        lotId: 'LOT-4088',
        metal: 'AU-750',
        metalPurity: '18K GOLD (AU-750)',
        weight: '28.4 G',
        primaryStone: 'OLD MINE DIAMOND · 0.45 CT',
        accentStones: 'SEED PEARLS · 6 PCS',
        hallmark: 'CHESTER · 1892',
        price: 2950,
        estimatedMin: 2750,
        estimatedMax: 3200,
        currency: '£',
        aiConfidence: 96,
        isVerified: true,
        createdAt: new Date(now - 26 * 60 * 60 * 1000), // Yesterday
      },
    ]);

    const stockPayload = [
      {
        user: user._id,
        name: '18k Hinged Bangles',
        sku: 'SKU-BNG-750',
        category: 'Bangles',
        metal: '18k Gold',
        metalCode: 'AU-750',
        quantity: 1,
        minimum: 5,
        lastSoldAt: new Date(now - 2 * 60 * 60 * 1000),
        iconName: 'watch_outlined',
      },
      {
        user: user._id,
        name: 'Platinum Pearl Drops',
        sku: 'SKU-EAR-950',
        category: 'Earrings',
        metal: 'Platinum',
        metalCode: 'PT-950',
        quantity: 1,
        minimum: 4,
        lastSoldAt: new Date(now - 24 * 60 * 60 * 1000),
        iconName: 'earbuds_outlined',
      },
      {
        user: user._id,
        name: 'Sapphire Cluster Rings',
        sku: 'SKU-RNG-750',
        category: 'Rings',
        metal: '18k Gold',
        metalCode: 'AU-750',
        quantity: 2,
        minimum: 4,
        lastSoldAt: new Date(now - 3 * 24 * 60 * 60 * 1000),
        iconName: 'diamond_outlined',
      },
      {
        user: user._id,
        name: 'Gold Chain Necklace',
        sku: 'SKU-CHN-750',
        category: 'Necklaces',
        metal: '18k Gold',
        metalCode: 'AU-750',
        quantity: 2,
        minimum: 5,
        lastSoldAt: new Date(now - 4 * 24 * 60 * 60 * 1000),
        iconName: 'diamond',
      },
    ];

    for (const item of stockPayload) {
      await StockItem.create(item);
    }

    console.log('Seeded Jwelx demo data successfully!');
    console.log('Demo credentials -> Email: elena@vance-estate.co.uk | Password: Password123');
    await mongoose.connection.close();
    process.exit(0);
  } catch (error) {
    console.error('Seed failed:', error.message);
    process.exit(1);
  }
};

seedData();
