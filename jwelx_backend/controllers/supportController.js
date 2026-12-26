const SupportTicket = require('../models/SupportTicket');

// POST /api/support
const createSupportTicket = async (req, res, next) => {
  try {
    const { email, subject, message } = req.body;

    if (!email || !message) {
      return res.status(400).json({
        success: false,
        message: 'Email and message are required to contact support',
      });
    }

    const ticket = await SupportTicket.create({
      email: email.trim().toLowerCase(),
      subject: subject || 'Vault Account Support',
      message: message.trim(),
    });

    res.status(201).json({
      success: true,
      message: 'Support request submitted. Our Assay Vault team will reach out shortly.',
      ticket,
    });
  } catch (error) {
    next(error);
  }
};

// GET /api/support
const getSupportTickets = async (req, res, next) => {
  try {
    const filter = req.query.email ? { email: req.query.email.trim().toLowerCase() } : {};
    const tickets = await SupportTicket.find(filter).sort({ createdAt: -1 }).limit(50);

    res.json({
      success: true,
      count: tickets.length,
      tickets,
    });
  } catch (error) {
    next(error);
  }
};

module.exports = {
  createSupportTicket,
  getSupportTickets,
};
