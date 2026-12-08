document.addEventListener('DOMContentLoaded', function () {
    const form = document.getElementById('add-cart-form');
    const message = document.getElementById('message');

    form.addEventListener('submit', function (e) {
        e.preventDefault();

        const productId = parseInt(document.getElementById('productId').value, 10);
        const quantity = parseInt(document.getElementById('quantity').value, 10);

        fetch('/cart/create', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ productId, quantity }),
        })
            .then((res) => res.json())
            .then((data) => {
                message.style.display = 'block';
                if (data.success) {
                    message.className = 'alert alert-success';
                    message.innerHTML = 'Item added to cart! <a href="/member/products" class="alert-link">Return to Products</a>';
                    form.reset();
                } else {
                    message.className = 'alert alert-danger';
                    message.innerHTML = `${data.message || 'Failed to add item'} <a href="/member/products" class="alert-link">Return to Products</a>`;
                }
            })
            .catch(() => {
                message.style.display = 'block';
                message.className = 'alert alert-danger';
                message.textContent = 'An error occurred';
            });
    });
});