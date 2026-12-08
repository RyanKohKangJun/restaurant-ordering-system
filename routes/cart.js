const express = require('express');
const router = express.Router();
const path = require('path');
const { ensureAuthenticated } = require('../middleware/auth');
const cartController = require('../controllers/cartController');

router.use(ensureAuthenticated);

// ---- PAGES (HTML) ----
router.get('/create', (req, res) => {
  res.sendFile(path.join(__dirname, '../views/cart/create.html'));
});

router.get('/retrieve/all', (req, res) => {
  res.sendFile(path.join(__dirname, '../views/cart/retrieve.html'));
});

router.get('/api/count', cartController.getCartCount);

// ---- JSON API ----
router.post('/create', cartController.addToCart);
router.get('/api/items', cartController.getCart);
router.put('/update', cartController.updateCart);
router.delete('/item/:productId', cartController.removeFromCart);

module.exports = router;