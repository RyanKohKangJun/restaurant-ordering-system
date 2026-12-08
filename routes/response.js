// routes/response.js — JSON API for feedback responses (Create / Read / Delete)
const express = require('express');
const router = express.Router();
const ResponseController = require('../controllers/responseController');
const { ensureAuthenticated } = require('../middleware/auth');

// POST /response - create a response (top-level or nested reply)
router.post('/', ensureAuthenticated, ResponseController.create);

// GET /response/:feedbackId - all responses for a feedback thread
router.get('/:feedbackId', ensureAuthenticated, ResponseController.list);

// DELETE /response/:id - delete own response
router.delete('/:id', ensureAuthenticated, ResponseController.remove);

module.exports = router;
