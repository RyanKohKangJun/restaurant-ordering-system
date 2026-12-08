const pool = require('../config/database');

class Feedback {
    static async create(memberId, orderId, productId, rating, commentText) {
        const result = await pool.query(
            'SELECT * FROM create_feedback($1, $2, $3, $4, $5)',
            [memberId, orderId, productId, rating, commentText]
        );
        return result.rows[0];
    }

    static async findAllByMember(memberId) {
        const result = await pool.query(
            'SELECT * FROM get_feedback($1)',
            [memberId]
        );
        return result.rows;
    }

    static async findByProduct(productId) {
        const result = await pool.query(
            'SELECT * FROM get_product_feedback($1)',
            [productId]
        );
        return result.rows;
    }

    static async update(feedbackId, memberId, rating, commentText) {
        const result = await pool.query(
            'SELECT * FROM update_feedback($1, $2, $3, $4)',
            [feedbackId, memberId, rating, commentText]
        );
        return result.rows[0];
    }

    static async remove(feedbackId, memberId) {
        const result = await pool.query(
            'SELECT * FROM delete_feedback($1, $2)',
            [feedbackId, memberId]
        );
        return result.rows[0];
    }

    static async findEligibleItems(memberId) {
        const query = `
            SELECT so.order_id, soi.product_id, p.name AS product_name, so.order_date
            FROM sale_order so
            JOIN sale_order_item soi ON soi.order_id = so.order_id
            JOIN product p ON p.product_id = soi.product_id
            WHERE so.member_id = $1
              AND so.status = 'COMPLETED'
              AND NOT EXISTS (
                  SELECT 1 FROM feedback f
                  WHERE f.member_id = so.member_id
                    AND f.order_id = so.order_id
                    AND f.product_id = soi.product_id
              )
            ORDER BY so.order_date DESC
        `;
        const result = await pool.query(query, [memberId]);
        return result.rows;
    }
}

module.exports = Feedback;
