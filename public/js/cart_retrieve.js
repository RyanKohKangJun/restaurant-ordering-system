document.addEventListener('DOMContentLoaded', function () {
    loadCart();
});

function loadCart() {
    fetch('/cart/api/items')
        .then((res) => res.json())
        .then((data) => {
            if (data.success) {
                renderCart(data.data.items);
                renderSummary(data.data.summary);
            }
        })
        .catch((err) => console.error('Error loading cart:', err));
}

function renderCart(items) {
    const tbody = document.getElementById('cart-tbody');
    const emptyMsg = document.getElementById('empty-cart');
    const tableContainer = document.getElementById('cart-table-container');

    if (items.length === 0) {
        tableContainer.style.display = 'none';
        emptyMsg.style.display = 'block';
        return;
    }

    tableContainer.style.display = 'block';
    emptyMsg.style.display = 'none';

    tbody.innerHTML = items
        .map((item) => {
            const unitPrice = parseFloat(item.product.price);
            const subtotal = (unitPrice * item.quantity).toFixed(2);
            return `
                <tr>
                    <td>${item.product.name} - ${item.product.description || ''}</td>
                    <td>${subtotal}</td>
                    <td>${unitPrice.toFixed(2)}</td>
                    <td>
                        <input type="number" min="1" value="${item.quantity}"
                               class="form-control form-control-sm quantity-input"
                               id="qty-${item.productId}" style="width: 80px;">
                    </td>
                    <td>
                        <button class="btn btn-sm btn-primary" onclick="updateItem(${item.productId})">Update</button>
                    </td>
                    <td>
                        <button class="btn btn-sm btn-danger" onclick="deleteItem(${item.productId})">Delete</button>
                    </td>
                </tr>
            `;
        })
        .join('');
}

function renderSummary(summary) {
    document.getElementById('total-quantity').textContent = summary.totalQuantity;
    document.getElementById('total-price').textContent = summary.totalCheckoutPrice.toFixed(2);
}

function updateItem(productId) {
    const quantity = parseInt(document.getElementById(`qty-${productId}`).value, 10);

    fetch('/cart/update', {
        method: 'PUT',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ productId, quantity }),
    })
        .then((res) => res.json())
        .then((data) => {
            if (data.success) {
                loadCart();
            } else {
                showMessage(data.message, false);
            }
        })
        .catch(() => showMessage('An error occurred', false));
}

function deleteItem(productId) {
    fetch(`/cart/item/${productId}`, { method: 'DELETE' })
        .then((res) => res.json())
        .then((data) => {
            if (data.success) {
                loadCart();
            } else {
                showMessage(data.message, false);
            }
        })
        .catch(() => showMessage('An error occurred', false));
}

function showMessage(text, success) {
    const message = document.getElementById('message');
    message.style.display = 'block';
    message.className = success ? 'alert alert-success' : 'alert alert-danger';
    message.textContent = text;
}