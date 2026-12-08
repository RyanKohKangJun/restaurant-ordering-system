// models/SaleOrder.js
const pool = require('../config/database');

class SaleOrder {
    // Calls the get_sale_order_summary(...) database function.
    // All filtering / sorting / grouping happens inside the function (DB level).
    static async getSummary({ startDate, endDate, category, sortBy, sortOrder }) {
        const result = await pool.query(
            'SELECT * FROM get_sale_order_summary($1, $2, $3, $4, $5)',
            [
                startDate || null,
                endDate || null,
                category || null,
                sortBy || 'order_date',
                sortOrder || 'DESC'
            ]
        );
        return result.rows;
    }
}

module.exports = SaleOrder;
