// models/Response.js
const pool = require('../config/database');

class Response {
    // Calls create_response(...). parentResponseId may be null (top-level)
    // or a response_id (nested reply).
    static async create(feedbackId, memberId, responseText, parentResponseId = null) {
        const result = await pool.query(
            'SELECT * FROM create_response($1, $2, $3, $4)',
            [feedbackId, memberId, responseText, parentResponseId]
        );
        return result.rows[0];
    }

    // Calls get_response(...) - the whole thread for one feedback.
    static async findByFeedback(feedbackId) {
        const result = await pool.query(
            'SELECT * FROM get_response($1)',
            [feedbackId]
        );
        return result.rows;
    }

    // Calls delete_response(...) - only the owner may delete.
    static async remove(responseId, memberId) {
        const result = await pool.query(
            'SELECT * FROM delete_response($1, $2)',
            [responseId, memberId]
        );
        return result.rows[0];
    }
}

module.exports = Response;
