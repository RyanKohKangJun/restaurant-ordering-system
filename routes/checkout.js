const express = require('express');
const router = express.Router();
const path = require('path');
const { ensureAuthenticated } = require('../middleware/auth');
const checkoutController = require('../controllers/checkoutController');

router.use(ensureAuthenticated);

// ---- PAGE (HTML) ----
router.get('/', (req, res) => {
  res.sendFile(path.join(__dirname, '../views/checkout.html'));
});

// ---- JSON API ----
router.get('/api/summary', checkoutController.getCheckout);
router.post('/place-order', checkoutController.submitOrder);

module.exports = router;