/**
 * Import function triggers from their respective submodules:
 *
 * const {onCall} = require("firebase-functions/v2/https");
 * const {onDocumentWritten} = require("firebase-functions/v2/firestore");
 *
 * See a full list of supported triggers at https://firebase.google.com/docs/functions
 */

const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { defineSecret } = require("firebase-functions/params");
const axios = require("axios");
const { setGlobalOptions } = require("firebase-functions");

const groqApiKey = defineSecret("GROQ_API_KEY");

exports.chatWithGroq = onCall(
  { secrets: [groqApiKey] },
  async (request) => {

    // Check whether the user is logged in
    if (!request.auth) {
      throw new HttpsError(
        "unauthenticated",
        "Please log in first."
      );
    }

    // Get the message sent by Flutter
    const message = request.data.message;

    // Check whether the message is valid
    if (typeof message !== "string" || !message.trim()) {
      throw new HttpsError(
        "invalid-argument",
        "Please provide a valid message."
      );
    }

    try {
  const response = await axios.post(
    "https://api.groq.com/openai/v1/chat/completions",
    {
        model: "openai/gpt-oss-20b",
        messages: [
            {
            role: "user",
            content: message
            }
        ]
    },
    {
      headers: {
            Authorization: `Bearer ${groqApiKey.value()}`,
            "Content-Type": "application/json"
      }
    }
  );

    return {
        reply: response.data.choices[0].message.content
    };

    } catch (error) {
    console.error("Groq API error:", error.response?.data || error.message);

    throw new HttpsError(
        "internal",
        "Unable to get an AI response. Please try again."
      );
    }
  }
);

// For cost control, you can set the maximum number of containers that can be
// running at the same time. This helps mitigate the impact of unexpected
// traffic spikes by instead downgrading performance. This limit is a
// per-function limit. You can override the limit for each function using the
// `maxInstances` option in the function's options, e.g.
// `onRequest({ maxInstances: 5 }, (req, res) => { ... })`.
// NOTE: setGlobalOptions does not apply to functions using the v1 API. V1
// functions should each use functions.runWith({ maxInstances: 10 }) instead.
// In the v1 API, each function can only serve one request per container, so
// this will be the maximum concurrent request count.
setGlobalOptions({ maxInstances: 10 });

// Create and deploy your first functions
// https://firebase.google.com/docs/functions/get-started

// exports.helloWorld = onRequest((request, response) => {
//   logger.info("Hello logs!", {structuredData: true});
//   response.send("Hello from Firebase!");
// });
