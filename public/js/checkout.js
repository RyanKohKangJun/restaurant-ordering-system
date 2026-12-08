document.addEventListener('DOMContentLoaded', function () {
    loadCheckout();

    document.getElementById('place-order-btn').addEventListener('click', placeOrder);
});

function loadCheckout() {
    fetch('/checkout/api/summary')
        .then((res) => res.json())
        .then((data) => {
            if (data.success) {
                renderCheckout(data.data);
            }
        })
        .catch((err) => console.error('Error loading checkout:', err));
}

function renderCheckout(checkout) {
    document.getElementById('subtotal').textContent = checkout.subtotal.toFixed(2);
    document.getElementById('after-discounts').textContent = checkout.priceAfterProductDiscounts.toFixed(2);
    document.getElementById('delivery-fee').textContent = checkout.deliveryFee.toFixed(2);
    document.getElementById('delivery-desc').textContent = checkout.deliveryDescription || '';
    document.getElementById('final-total').textContent = checkout.finalTotal.toFixed(2);

    const discountsList = document.getElementById('discounts-list');
    if (checkout.appliedDiscounts.length === 0) {
        discountsList.innerHTML = '<p class="text-muted">No discounts applied</p>';
    } else {
        discountsList.innerHTML = checkout.appliedDiscounts
            .map((d) => `<p class="text-success mb-1">- ${d.description}: -$${d.amount.toFixed(2)}</p>`)
            .join('');
    }
}

function placeOrder() {
    fetch('/checkout/place-order', { method: 'POST' })
        .then((res) => res.json())
        .then((data) => {
            const message = document.getElementById('message');
            message.style.display = 'block';
            if (data.success) {
                message.className = 'alert alert-success';
                message.innerHTML = 'Order placed successfully! <a href="/member/products" class="alert-link">Return to Products</a>';
            } else {
                message.className = 'alert alert-danger';
                message.innerHTML = `${data.message || 'Failed to place order'} <a href="/member/products" class="alert-link">Return to Products</a>`;
            }
            loadCheckout();
        })
        .catch(() => {
            const message = document.getElementById('message');
            message.style.display = 'block';
            message.className = 'alert alert-danger';
            message.innerHTML = 'An error occurred <a href="/member/products" class="alert-link">Return to Products</a>';
            loadCheckout();
        });
}