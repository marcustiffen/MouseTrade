const admin = require("firebase-admin");
const functions = require("firebase-functions/v2");
const {CloudTasksClient} = require("@google-cloud/tasks");

admin.initializeApp();

// Initialize Cloud Tasks client
const tasksClient = new CloudTasksClient();

// Configuration
const PROJECT_ID = "mousetradeapp";
const LOCATION = "us-central1"; // Change to your preferred region
const QUEUE_NAME = "shift-deletion-queue";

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

// Existing notification function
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

// Helper function to send FCM notification directly
const sendFCMNotification = async (token, title, message) => {
  if (!token) {
    console.warn("No FCM token provided, skipping notification");
    return null;
  }

  try {
    const response = await admin.messaging().send({
      notification: {title, body: message},
      token,
    });
    console.log(`Notification sent successfully: ${response}`);
    return response;
  } catch (error) {
    console.error("Error sending FCM notification:", error);
    // Don't throw - we want to continue with other operations
    return null;
  }
};

// Helper function to schedule Cloud Task for shift deletion
const scheduleShiftDeletion = async (shiftId, deleteDate) => {
  try {
    const queuePath = tasksClient.queuePath(PROJECT_ID, LOCATION, QUEUE_NAME);

    // Convert Firestore Timestamp to seconds for Cloud Tasks
    const scheduleTime = {
      seconds: deleteDate.seconds,
    };

    // Create the task payload
    const task = {
      httpRequest: {
        httpMethod: "POST",
        url: `https://${LOCATION}-${PROJECT_ID}.cloudfunctions.net/deleteShiftTask`,
        headers: {
          "Content-Type": "application/json",
        },
        body: Buffer.from(JSON.stringify({
          shiftId: shiftId,
        })).toString("base64"),
      },
      scheduleTime: scheduleTime,
    };

    // Create the task
    const [response] = await tasksClient.createTask({
      parent: queuePath,
      task: task,
    });

    console.log(`Scheduled deletion task: ${shiftId}: ${response.name}`);
    return response;
  } catch (error) {
    console.error(`Error scheduling deletion task: ${shiftId}:`, error);
    throw error;
  }
};


// 1. Firestore trigger to schedule deletion when shift is created
exports.scheduleShiftDeletion = functions.firestore.onDocumentCreated(
    {
      document: "shifts/{shiftId}",
      timeoutSeconds: 60,
    },
    async (event) => {
      try {
        const shiftData = event.data.data();
        const shiftId = event.params.shiftId;

        if (!shiftData.deleteDate) {
          console.log(`Shift ${shiftId} has 
no deleteDate, skipping task scheduling`);
          return;
        }

        console.log(`Scheduling deletion f
or shift ${shiftId} at ${shiftData.deleteDate.toDate()}`);

        await scheduleShiftDeletion(shiftId, shiftData.deleteDate);

        console.log(`Successfully scheduled deletion task: ${shiftId}`);
      } catch (error) {
        console.error("Error scheduling shift deletion:", error);
      }
    },
);

// 2. Cloud Task endpoint to delete specific shift
exports.deleteShiftTask = functions.https.onRequest(
    {
      timeoutSeconds: 60,
      memory: "256MiB",
    },
    async (req, res) => {
      // Security: Verify request is from Cloud Tasks
      const isCloudTask = req.get("X-CloudTasks-QueueName") === QUEUE_NAME;

      if (!isCloudTask) {
        console.error("Unauthorized request to deleteShiftTask");
        return res.status(403).send({error: "Forbidden"});
      }

      if (!validateRequest(req, res, ["shiftId"])) return;

      const {shiftId} = req.body;

      try {
        const db = admin.firestore();
        const shiftRef = db.collection("shifts").doc(shiftId);

        // Check if shift exists before deletion
        const shiftDoc = await shiftRef.get();

        if (!shiftDoc.exists) {
          console.log(`Shift ${shiftId} no longer exists, task completed`);
          return res.status(200).send({
            success: true,
            message: "Shift already deleted or does not exist",
          });
        }

        // Delete the specific shift document
        await shiftRef.delete();

        console.log(`Successfully deleted shift ${shiftId} via Cloud Task`);

        return res.status(200).send({
          success: true,
          message: `Shift ${shiftId} deleted successfully`,
          deletedAt: new Date().toISOString(),
        });
      } catch (error) {
        console.error(`Error deleting shift ${shiftId}:`, error);
        // Return 500 so Cloud Tasks will retry
        return res.status(500).send({
          error: "Failed to delete shift",
          shiftId: shiftId,
        });
      }
    },
);

// 3. Enhanced safety net cleanup function (existing with improvements)
exports.cleanupExpiredShifts = functions.scheduler.onSchedule(
    {
      schedule: "0 2 * * *", // Run daily at 2 AM
      timeZone: "UTC",
      timeoutSeconds: 300,
    },
    async (event) => {
      try {
        console.log("Starting safety net cleanup of expired shifts...");

        const db = admin.firestore();
        const now = admin.firestore.Timestamp.now();
        const shiftsRef = db.collection("shifts");

        // Get shifts that should have been deleted by now
        const snapshot = await shiftsRef
            .where("deleteDate", "<=", now)
            .get();

        if (snapshot.empty) {
          console.log("No expired shifts found by safety net");
          return;
        }

        const expiredShifts = [];
        snapshot.forEach((doc) => {
          expiredShifts.push({
            id: doc.id,
            userId: doc.data().userId,
            deleteDate: doc.data().deleteDate.toDate(),
          });
        });

        console.log(`Safety net found ${expiredShifts.length} expired shifts`);

        // Delete expired shifts in batches
        const batch = db.batch();
        expiredShifts.forEach((shift) => {
          const shiftRef = shiftsRef.doc(shift.id);
          batch.delete(shiftRef);
        });

        await batch.commit();

        console.log(`Safety net deleted ${expiredShifts.length}`,
            expiredShifts.map((s) => s.id));
      } catch (error) {
        console.error("Error in safety net cleanup:", error);
        throw error;
      }
    },
);

// Enhanced cleanup with notifications before deletion
exports.cleanupRelatedTrades = functions.firestore.onDocumentUpdated(
    {
      document: "shiftTrades/{tradeId}",
      timeoutSeconds: 120, // Increased timeout for notifications
    },
    async (event) => {
      try {
        const beforeData = event.data.before.data();
        const afterData = event.data.after.data();

        if (!beforeData || !afterData) {
          console.log("No data found in trade update event");
          return;
        }

        // Check if status changed to "accepted"
        const statusChanged = beforeData.status !== afterData.status;
        const isNowAccepted = afterData.status === "accepted";

        if (!statusChanged || !isNowAccepted) {
          console.log("Trade status did not change to accepted");
          return;
        }

        const acceptedTradeId = event.params.tradeId;
        const shiftRequestedId = afterData.shiftRequested;

        if (!shiftRequestedId) {
          console.log("No shiftRequested found in accepted trade");
          return;
        }

        console.log(`Trade ${acceptedTradeId} accepted for shift
 ${shiftRequestedId}, processing related trades...`);

        const db = admin.firestore();
        const tradesRef = db.collection("shiftTrades");
        const usersRef = db.collection("users");

        // Find all other trades requesting the same shift
        const relatedTradesQuery = tradesRef
            .where("shiftRequested", "==", shiftRequestedId)
            .where(admin.firestore.FieldPath.documentId(),
                "!=", acceptedTradeId);

        const relatedTradesSnapshot = await relatedTradesQuery.get();

        if (relatedTradesSnapshot.empty) {
          console.log("No related trades found to process");
          return;
        }

        const tradesToProcess = [];
        const userIds = new Set();

        // Collect trade data and unique user IDs
        relatedTradesSnapshot.forEach((doc) => {
          const tradeData = doc.data();
          const trade = {
            id: doc.id,
            fromUserId: tradeData.fromUserId,
            toUserId: tradeData.toUserId,
            status: tradeData.status,
            shiftOffered: tradeData.shiftOffered,
          };

          tradesToProcess.push(trade);

          // Add both users to the set for batch fetching
          if (trade.fromUserId) userIds.add(trade.fromUserId);
          if (trade.toUserId) userIds.add(trade.toUserId);
        });

        console.log(`Found ${tradesToProcess.length} 
related trades to process`);

        // Batch fetch all relevant users
        const userTokens = new Map();
        if (userIds.size > 0) {
          const userPromises = Array.from(userIds).map(async (userId) => {
            try {
              const userDoc = await usersRef.doc(userId).get();
              if (userDoc.exists) {
                const userData = userDoc.data();
                if (userData.fcmToken) {
                  userTokens.set(userId, userData.fcmToken);
                }
              }
            } catch (error) {
              console.error(`Error fetching user ${userId}:`, error);
            }
          });

          await Promise.all(userPromises);
        }

        console.log(`Fetched FCM tokens for ${userTokens.size} users`);

        // Send notifications to affected users
        const notificationPromises = [];

        for (const trade of tradesToProcess) {
          // Notify the user who made the trade request (fromUserId)
          if (trade.fromUserId && userTokens.has(trade.fromUserId)) {
            const token = userTokens.get(trade.fromUserId);
            notificationPromises.push(
                sendFCMNotification(
                    token,
                    "Trade Request Declined",
                    "Your shift trade request was declined because another trade was accepted.", // eslint-disable-line max-len
                ).catch((error) => {
                  console.error(`Failed to notify user ${trade.fromUserId}:`,
                      error);
                }),
            );
          }
        }

        // Wait for all notifications to be sent (or fail gracefully)
        if (notificationPromises.length > 0) {
          console.log(`Sending ${notificationPromises.length} 
notifications...`);
          await Promise.allSettled(notificationPromises);
          console.log("Notification sending completed");
        }

        // Now delete the trades in batch
        console.log(`Deleting ${tradesToProcess.length} related trades...`);
        const batch = db.batch();
        tradesToProcess.forEach((trade) => {
          const tradeRef = tradesRef.doc(trade.id);
          batch.delete(tradeRef);
        });

        await batch.commit();

        console.log(`Successfully processed and deleted 
${tradesToProcess.length} related trades:`,
        tradesToProcess.map((t) => t.id));

        // Log summary
        console.log(`Summary - Trade ${acceptedTradeId} 
acceptance processed:`, {
          relatedTradesDeleted: tradesToProcess.length,
          notificationsSent: notificationPromises.length,
          usersWithTokens: userTokens.size,
        });
      } catch (error) {
        console.error("Error processing related trades:", error);
        throw error; // Re-throw to mark the function as failed
      }
    },
);
