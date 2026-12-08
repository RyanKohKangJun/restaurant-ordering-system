const Feedback = require('../models/Feedback');

class FeedbackController {

    static async list(req, res) {
        try {
            const memberId = req.user.user_id;
            const feedback = await Feedback.findAllByMember(memberId);
            res.json({ success: true, feedback });
        } catch (err) {
            console.error('Error listing feedback:', err);
            res.status(400).json({ success: false, message: err.message });
        }
    }

    static async create(req, res) {
        try {
            const { order_id, product_id, rating, comment_text } = req.body;
            const memberId = req.user.user_id;

            const feedback = await Feedback.create(memberId, order_id, product_id, rating, comment_text);
            res.status(201).json({ success: true, feedback });
        } catch (err) {
            console.error('Error creating feedback:', err.message);
            res.status(400).json({ success: false, message: err.message });
        }
    }

    static async byProduct(req, res) {
        try {
            const { productId } = req.params;
            const feedback = await Feedback.findByProduct(productId);
            res.json({ success: true, feedback, currentMemberId: req.user.user_id });
        } catch (err) {
            console.error('Error listing product feedback:', err.message);
            res.status(400).json({ success: false, message: err.message });
        }
    }

    static async update(req, res) {
        try {
            const { id } = req.params;
            const { rating, comment_text } = req.body;
            const memberId = req.user.user_id;

            const feedback = await Feedback.update(id, memberId, rating, comment_text);
            res.json({ success: true, feedback });
        } catch (err) {
            console.error('Error updating feedback:', err.message);
            res.status(400).json({ success: false, message: err.message });
        }
    }

    static async eligible(req, res) {
        try {
            const memberId = req.user.user_id;
            const items = await Feedback.findEligibleItems(memberId);
            res.json({ success: true, items });
        } catch (err) {
            console.error('Error listing eligible items:', err.message);
            res.status(400).json({ success: false, message: err.message });
        }
    }

    static async remove(req, res) {
        try {
            const { id } = req.params;
            const memberId = req.user.user_id;

            await Feedback.remove(id, memberId);
            res.json({ success: true });
        } catch (err) {
            console.error('Error deleting feedback:', err.message);
            res.status(400).json({ success: false, message: err.message });
        }
    }
}

module.exports = FeedbackController;
