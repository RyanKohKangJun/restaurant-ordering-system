const cartModel = require('../models/Cart');

async function getCartCount(req, res) {
  try {
    const memberId = req.user.user_id;
    const count = await cartModel.getCartItemCount(memberId);
    return res.status(200).json({ success: true, data: { count } });
  } catch (err) {
    return res.status(400).json({ success: false, message: err.message });
  }
}

async function addToCart(req, res) {
  try {
    const memberId = req.user.user_id;
    const { productId, quantity } = req.body;

    if (!productId || !quantity) {
      return res.status(400).json({
        success: false,
        message: 'productId and quantity are required',
      });
    }

    const item = await cartModel.createCartItems(
      memberId,
      Number(productId),
      Number(quantity)
    );

    return res.status(201).json({ success: true, data: item });
  } catch (err) {
    return res.status(400).json({ success: false, message: err.message });
  }
}

async function getCart(req, res) {
  try {
    const memberId = req.user.user_id;
    const items = await cartModel.getCartItems(memberId);
    const summary = await cartModel.getCartSummary(memberId);

    return res.status(200).json({ success: true, data: { items, summary } });
  } catch (err) {
    return res.status(400).json({ success: false, message: err.message });
  }
}

async function updateCart(req, res) {
  try {
    const memberId = req.user.user_id;
    const { productId, quantity } = req.body;

    if (!productId || !quantity) {
      return res.status(400).json({
        success: false,
        message: 'productId and quantity are required',
      });
    }

    const item = await cartModel.updateCartItems(
      memberId,
      Number(productId),
      Number(quantity)
    );

    return res.status(200).json({ success: true, data: item });
  } catch (err) {
    return res.status(400).json({ success: false, message: err.message });
  }
}

async function removeFromCart(req, res) {
  try {
    const memberId = req.user.user_id;
    const { productId } = req.params;

    await cartModel.deleteCartItems(memberId, Number(productId));

    return res.status(200).json({ success: true, message: 'Item removed from cart' });
  } catch (err) {
    return res.status(400).json({ success: false, message: err.message });
  }
}

module.exports = {
  getCartCount,
  addToCart,
  getCart,
  updateCart,
  removeFromCart,
};