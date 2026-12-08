// routes/feedbackPage.js — serves the feedback HTML pages (mirrors productsPage.js)
const express = require('express');
const path = require('path');
const { ensureAuthenticated } = require('../middleware/auth');

const router = express.Router();

// GET /member/feedback - list page ("Retrieve All My Feedback")
router.get('/feedback', ensureAuthenticated, (req, res) => {
    res.sendFile(path.join(__dirname, '../views/feedback/index.html'));
});

// GET /member/feedback/create - create page
router.get('/feedback/create', ensureAuthenticated, (req, res) => {
    res.sendFile(path.join(__dirname, '../views/feedback/create.html'));
});

// GET /member/feedback/edit - edit page
router.get('/feedback/edit', ensureAuthenticated, (req, res) => {
    res.sendFile(path.join(__dirname, '../views/feedback/edit.html'));
});

module.exports = router;
