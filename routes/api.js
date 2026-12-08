// routes/api.js
const express = require('express');
const router = express.Router();
const SaleOrder = require('../models/SaleOrder');
const Product = require('../models/Product');
const { ensureAuthenticated, ensureAdmin } = require('../middleware/auth');

// Auth status (used by some front-end checks)
router.get('/auth/status', (req, res) => {
    if (req.session && req.session.userId) {
        return res.json({
            authenticated: true,
            user: {
                id: req.session.userId,
                role: req.session.userRole,
                name: req.session.userName
            }
        });
    }
    res.json({ authenticated: false });
});

// GET /api/dashboard - admin-only summary data for the dashboard.
// All data logic is in the get_sale_order_summary() DB function;
// this route just passes filters through and shapes the response
// to what public/js/dashboard.js expects.
router.get('/dashboard', ensureAuthenticated, ensureAdmin, async (req, res) => {
    try {
        const filters = {
            startDate: req.query.start_date || null,
            endDate: req.query.end_date || null,
            category: req.query.category || null,
            sortBy: req.query.sort_by || 'order_date',
            sortOrder: req.query.sort_order || 'DESC'
        };

        const orders = await SaleOrder.getSummary(filters);
        const categories = await Product.getCategories();

        res.json({
            success: true,
            orders,
            categories,
            filters,
            user: {
                id: req.session.userId,
                role: req.session.userRole,
                name: req.session.userName
            }
        });
    } catch (error) {
        console.error('Dashboard API error:', error.message);
        res.status(400).json({ success: false, message: error.message });
    }
});

module.exports = router;
