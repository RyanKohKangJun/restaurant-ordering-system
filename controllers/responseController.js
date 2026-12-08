// controllers/responseController.js
const Response = require('../models/Response');

class ResponseController {
    // GET /response/:feedbackId - all responses (thread) for a feedback
    static async list(req, res) {
        try {
            const { feedbackId } = req.params;
            const responses = await Response.findByFeedback(feedbackId);
            res.json({ success: true, responses, currentMemberId: req.user.user_id });
        } catch (err) {
            console.error('Error listing responses:', err.message);
            res.status(400).json({ success: false, message: err.message });
        }
    }

    // POST /response - create a response (top-level or nested reply)
    static async create(req, res) {
        try {
            const { feedback_id, response_text, parent_response_id } = req.body;
            const memberId = req.user.user_id;

            const response = await Response.create(
                feedback_id,
                memberId,
                response_text,
                parent_response_id || null
            );
            res.status(201).json({ success: true, response });
        } catch (err) {
            // err.message is the RAISE EXCEPTION text from create_response()
            console.error('Error creating response:', err.message);
            res.status(400).json({ success: false, message: err.message });
        }
    }

    // DELETE /response/:id - delete own response (children cascade)
    static async remove(req, res) {
        try {
            const { id } = req.params;
            const memberId = req.user.user_id;

            await Response.remove(id, memberId);
            res.json({ success: true });
        } catch (err) {
            console.error('Error deleting response:', err.message);
            res.status(400).json({ success: false, message: err.message });
        }
    }
}

module.exports = ResponseController;
