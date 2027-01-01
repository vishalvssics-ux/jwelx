require('dotenv').config();

const mongoose = require('mongoose');
const connectDB = require('./config/db');
const User = require('./models/User');

const ADMIN_EMAIL = (process.env.ADMIN_EMAIL || 'admin@caratlens.com').toLowerCase().trim();
const ADMIN_PASSWORD = process.env.ADMIN_PASSWORD || 'Admin@1234';
const ADMIN_NAME = process.env.ADMIN_NAME || 'CaratLens Admin';

const seedAdmin = async () => {
  await connectDB();

  let admin = await User.findOne({ email: ADMIN_EMAIL });
  if (!admin) {
    admin = await User.create({
      fullName: ADMIN_NAME,
      businessName: 'CaratLens HQ',
      email: ADMIN_EMAIL,
      password: ADMIN_PASSWORD,
      phone: '+44 20 7946 0000',
      role: 'admin',
      isEmailVerified: true,
      agreeTerms: true,
    });
    console.log(`Created admin user: ${ADMIN_EMAIL} (password: ${ADMIN_PASSWORD})`);
  } else {
    admin.role = 'admin';
    admin.isEmailVerified = true;
    admin.password = ADMIN_PASSWORD;
    await admin.save();
    console.log(`Updated existing admin user: ${ADMIN_EMAIL} (password reset to env/default)`);
  }

  await mongoose.disconnect();
};

seedAdmin().catch((err) => {
  console.error('Failed to seed admin user:', err.message);
  process.exit(1);
});
