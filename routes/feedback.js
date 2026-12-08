// routes/Feedback.js — JSON API for feedback CRUD
const express = require('express');
const router = express.Router();
const FeedbackController = require('../controllers/feedbackController');
const { ensureAuthenticated } = require('../middleware/auth');

// GET /feedback - list all of my feedback
router.get('/', ensureAuthenticated, FeedbackController.list);

// POST /feedback - create new feedback
router.post('/', ensureAuthenticated, FeedbackController.create);

// GET /feedback/eligible/list - order/product combos this member can still review
// (must come before /:id routes so Express doesn't treat "eligible" as an :id)
router.get('/eligible/list', ensureAuthenticated, FeedbackController.eligible);

// GET /feedback/product/:productId - all feedback for one product (every member)
router.get('/product/:productId', ensureAuthenticated, FeedbackController.byProduct);

// PUT /feedback/:id - update existing feedback
router.put('/:id', ensureAuthenticated, FeedbackController.update);

// DELETE /feedback/:id - delete existing feedback
router.delete('/:id', ensureAuthenticated, FeedbackController.remove);

module.exports = router;
