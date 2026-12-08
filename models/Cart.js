const prisma = require('../prisma/client');

// Get or create a cart for a member (since each member has exactly one cart)
async function getOrCreateCart(memberId) {
  let cart = await prisma.cart.findUnique({
    where: { memberId },
  });

  if (!cart) {
    cart = await prisma.cart.create({
      data: { memberId },
    });
  }

  return cart;
}

async function getCartItemCount(memberId) {
  const { totalQuantity } = await getCartSummary(memberId);
  return totalQuantity;
}

async function createCartItems(memberId, productId, quantity) {
  if (!Number.isInteger(quantity) || quantity <= 0) {
    throw new Error('Quantity must be a positive integer');
  }

  const product = await prisma.product.findUnique({
    where: { productId },
  });

  if (!product) {
    throw new Error('Product not found');
  }

  const cart = await getOrCreateCart(memberId);

  // If this product is already in the cart, increase quantity instead of duplicating the row
  const existingItem = await prisma.cartItem.findUnique({
    where: {
      cartId_productId: {
        cartId: cart.cartId,
        productId,
      },
    },
  });

  if (existingItem) {
    return prisma.cartItem.update({
      where: { cartItemId: existingItem.cartItemId },
      data: { quantity: existingItem.quantity + quantity },
    });
  }

  return prisma.cartItem.create({
    data: {
      cartId: cart.cartId,
      productId,
      quantity,
    },
  });
}

async function getCartItems(memberId) {
  const cart = await getOrCreateCart(memberId);

  return prisma.cartItem.findMany({
    where: { cartId: cart.cartId },
    include: { product: true },
    orderBy: { addedAt: 'asc' },
  });
}

async function getCartSummary(memberId) {
  const items = await getCartItems(memberId);

  let totalQuantity = 0;
  let totalCheckoutPrice = 0;

  for (const item of items) {
    const subtotal = Number(item.product.price) * item.quantity;
    totalQuantity += item.quantity;
    totalCheckoutPrice += subtotal;
  }

  return {
    totalQuantity,
    totalCheckoutPrice: Number(totalCheckoutPrice.toFixed(2)),
  };
}

async function updateCartItems(memberId, productId, quantity) {
  if (!Number.isInteger(quantity) || quantity <= 0) {
    throw new Error('Quantity must be a positive integer');
  }

  const cart = await getOrCreateCart(memberId);

  const existingItem = await prisma.cartItem.findUnique({
    where: {
      cartId_productId: {
        cartId: cart.cartId,
        productId,
      },
    },
  });

  if (!existingItem) {
    throw new Error('Item not found in cart');
  }

  return prisma.cartItem.update({
    where: { cartItemId: existingItem.cartItemId },
    data: { quantity },
  });
}

async function deleteCartItems(memberId, productId) {
  const cart = await getOrCreateCart(memberId);

  const existingItem = await prisma.cartItem.findUnique({
    where: {
      cartId_productId: {
        cartId: cart.cartId,
        productId,
      },
    },
  });

  if (!existingItem) {
    throw new Error('Item not found in cart');
  }

  return prisma.cartItem.delete({
    where: { cartItemId: existingItem.cartItemId },
  });
}

module.exports = {
  getCartItemCount,
  getOrCreateCart, 
  createCartItems,
  getCartItems,
  getCartSummary,
  updateCartItems,
  deleteCartItems,
};