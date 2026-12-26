/**
 * Simulated Carat-v4.2 AI jewellery hallmark, gemstone, and valuation analyzer.
 * Designed so it can easily be swapped for a real Vision/ML API (e.g., Gemini Vision or custom CV model).
 */

const SAMPLE_PROFILES = [
  {
    title: '18k Ceylon Sapphire & Diamond Cluster',
    shortName: 'Ceylon Sapphire Ring',
    category: 'ESTATE RING',
    era: 'c. 1965',
    metalCode: 'AU-750',
    metalPurity: '18K GOLD (AU-750)',
    primaryStone: 'SAPPHIRE · 1.60 CT',
    accentStones: '12 DIAMONDS · 0.50 CT',
    hallmark: 'LONDON · 1965',
    weight: '2.10 CT',
    estimatedMin: 4600,
    estimatedMax: 5100,
    recommendedPrice: 4850,
    currency: '£',
    matchConfidence: 98,
  },
  {
    title: 'Platinum Art Deco Colombian Emerald Pendant',
    shortName: 'Art Deco Emerald Pendant',
    category: 'PENDANT',
    era: 'c. 1928',
    metalCode: 'PT-950',
    metalPurity: 'PLATINUM (PT-950)',
    primaryStone: 'EMERALD · 1.35 CT',
    accentStones: '8 BAGUETTE DIAMONDS · 0.30 CT',
    hallmark: 'BIRMINGHAM · 1928',
    weight: '1.65 CT',
    estimatedMin: 5900,
    estimatedMax: 6500,
    recommendedPrice: 6200,
    currency: '£',
    matchConfidence: 95,
  },
  {
    title: 'Victorian 18k Engraved Hinged Bangle',
    shortName: 'Victorian Hinged Bangle',
    category: 'BANGLE',
    era: 'c. 1892',
    metalCode: 'AU-750',
    metalPurity: '18K GOLD (AU-750)',
    primaryStone: 'OLD MINE DIAMOND · 0.45 CT',
    accentStones: 'SEED PEARLS · 6 PCS',
    hallmark: 'CHESTER · 1892',
    weight: '28.4 G',
    estimatedMin: 2750,
    estimatedMax: 3200,
    recommendedPrice: 2950,
    currency: '£',
    matchConfidence: 96,
  },
  {
    title: 'Platinum South Sea Pearl Drop Earrings',
    shortName: 'Platinum Pearl Drops',
    category: 'EARRINGS',
    era: 'c. 1954',
    metalCode: 'PT-950',
    metalPurity: 'PLATINUM (PT-950)',
    primaryStone: 'SOUTH SEA PEARL · 11.2 MM',
    accentStones: '16 PAVÉ DIAMONDS · 0.40 CT',
    hallmark: 'LONDON · 1954',
    weight: '9.8 G',
    estimatedMin: 3100,
    estimatedMax: 3600,
    recommendedPrice: 3350,
    currency: '£',
    matchConfidence: 97,
  },
];

const analyzeJewelleryImage = ({ imageUrl = '', captureMode = 'Full Piece', hint = '' } = {}) => {
  const combined = `${imageUrl} ${captureMode} ${hint}`.toLowerCase();

  let profile = SAMPLE_PROFILES[0];
  if (combined.includes('emerald') || combined.includes('pendant')) {
    profile = SAMPLE_PROFILES[1];
  } else if (combined.includes('bangle') || combined.includes('victorian')) {
    profile = SAMPLE_PROFILES[2];
  } else if (combined.includes('pearl') || combined.includes('earring')) {
    profile = SAMPLE_PROFILES[3];
  } else if (captureMode === 'Hallmark') {
    profile = { ...SAMPLE_PROFILES[0], matchConfidence: 99 };
  } else if (captureMode === 'Gemstone') {
    profile = { ...SAMPLE_PROFILES[1], matchConfidence: 97 };
  }

  return {
    modelVersion: 'CARAT-V4.2',
    stages: {
      metalDetection: {
        status: 'COMPLETED',
        detectedValue: profile.metalCode.startsWith('PT') ? '950 PT' : '18K AU',
      },
      gemstoneMatching: {
        status: 'COMPLETED',
        detectedValue: profile.primaryStone,
      },
      valuationRange: {
        status: 'COMPLETED',
        detectedValue: `${profile.currency}${profile.estimatedMin.toLocaleString()} – ${profile.currency}${profile.estimatedMax.toLocaleString()}`,
      },
    },
    result: {
      ...profile,
      subtitle: `${profile.category} · ${profile.era}`,
      estimatedRangeDisplay: `Est. ${profile.currency}${profile.estimatedMin.toLocaleString()} – ${profile.currency}${profile.estimatedMax.toLocaleString()}`,
    },
  };
};

module.exports = { analyzeJewelleryImage };
