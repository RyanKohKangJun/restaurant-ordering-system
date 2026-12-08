const checkoutModel = require('../models/Checkout');

async function getCheckout(req, res) {
  try {
    const memberId = req.user.user_id;
    const checkout = await checkoutModel.calculateCheckout(memberId);

    return res.status(200).json({ success: true, data: checkout });
  } catch (err) {
    return res.status(400).json({ success: false, message: err.message });
  }
}

async function submitOrder(req, res) {
  try {
    const memberId = req.user.user_id;
    const result = await checkoutModel.placeOrder(memberId);

    return res.status(200).json({ success: true, data: result });
  } catch (err) {
    return res.status(400).json({ success: false, message: err.message });
  }
}

module.exports = {
  getCheckout,
  submitOrder,
};
