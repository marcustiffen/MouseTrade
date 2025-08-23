const admin = require("firebase-admin");
const functions = require("firebase-functions/v2");

admin.initializeApp();

// Utility function for error handling
const handleHttpError = (res, error, message) => {
  console.error(`Error: ${message}:`, error);
  return res.status(500).send({error: message});
};

// Utility function for input validation
const validateRequest = (req, res, requiredFields) => {
  const missingFields = requiredFields.filter((field) => !req.body[field]);
  if (missingFields.length > 0) {
    res.status(400).send({
      error: `Missing required fields: ${missingFields.join(", ")}`,
    });
    return false;
  }
  return true;
};

exports.sendNotification = functions.https.onRequest(async (req, res) => {
  if (!validateRequest(req, res, [
    "token", "message", "title"],
  )) return;
  const {token, message, title} = req.body;

  try {
    const response = await admin.messaging().send({
      notification: {title, body: message},
      token,
    });

    return res.status(200).send({success: true, messageId: response});
  } catch (error) {
    return handleHttpError(res, error, "Error sending notification");
  }
});
