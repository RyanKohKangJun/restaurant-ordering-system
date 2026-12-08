const prisma = require('../prisma/client');
const { getCartItems, getCartSummary } = require('./Cart');

async function calculateCheckout(memberId) {
  const items = await getCartItems(memberId);
  const { totalQuantity, totalCheckoutPrice } = await getCartSummary(memberId);

  const rules = await prisma.discountRule.findMany({
    where: { isActive: true },
  });

  let productDiscountTotal = 0;
  const appliedDiscounts = [];

  const qtyRules = rules.filter((r) => r.ruleType === 'PRODUCT_QTY');
  for (const item of items) {
    for (const rule of qtyRules) {
      if (rule.productId === item.productId && item.quantity >= rule.minQuantity) {
        const itemSubtotal = Number(item.product.price) * item.quantity;
        const discountAmount = (itemSubtotal * Number(rule.discountValue)) / 100;
        productDiscountTotal += discountAmount;
        appliedDiscounts.push({
          type: 'PRODUCT_QTY',
          description: rule.description,
          amount: Number(discountAmount.toFixed(2)),
        });
      }
    }
  }

  const valueRules = rules.filter((r) => r.ruleType === 'CART_VALUE');
  for (const rule of valueRules) {
    if (totalCheckoutPrice >= Number(rule.minCartValue)) {
      const discountAmount = (totalCheckoutPrice * Number(rule.discountValue)) / 100;
      productDiscountTotal += discountAmount;
      appliedDiscounts.push({
        type: 'CART_VALUE',
        description: rule.description,
        amount: Number(discountAmount.toFixed(2)),
      });
    }
  }

  const priceAfterProductDiscounts = totalCheckoutPrice - productDiscountTotal;

  const deliveryRules = rules
    .filter((r) => r.ruleType === 'DELIVERY_TIER')
    .sort((a, b) => {
      const aMax = a.maxOrderValue === null ? Infinity : Number(a.maxOrderValue);
      const bMax = b.maxOrderValue === null ? Infinity : Number(b.maxOrderValue);
      return aMax - bMax;
    });

  let deliveryFee = 0;
let deliveryDescription = '';

if (items.length > 0) {
  for (const rule of deliveryRules) {
    const max = rule.maxOrderValue === null ? Infinity : Number(rule.maxOrderValue);
    if (priceAfterProductDiscounts < max || max === Infinity) {
      deliveryFee = Number(rule.discountValue);
      deliveryDescription = rule.description;
      break;
    }
  }
}

  const finalTotal = priceAfterProductDiscounts + deliveryFee;

  return {
    totalQuantity,
    subtotal: totalCheckoutPrice,
    productDiscountTotal: Number(productDiscountTotal.toFixed(2)),
    appliedDiscounts,
    priceAfterProductDiscounts: Number(priceAfterProductDiscounts.toFixed(2)),
    deliveryFee,
    deliveryDescription,
    finalTotal: Number(finalTotal.toFixed(2)),
  };
}

async function placeOrder(memberId) {
  const cart = await prisma.cart.findUnique({ where: { memberId } });

  if (!cart) {
    throw new Error('Cart not found');
  }

  const itemCount = await prisma.cartItem.count({ where: { cartId: cart.cartId } });

  if (itemCount === 0) {
    throw new Error('Cannot place an order with an empty cart');
  }

  await prisma.$executeRaw`CALL place_orders(${cart.cartId})`;

  return { message: 'Order processed' };
}
module.exports = {
  calculateCheckout,
  placeOrder,
};