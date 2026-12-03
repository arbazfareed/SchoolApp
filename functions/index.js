const { onCall } = require("firebase-functions/v2/https");
const { initializeApp } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");
const { getFirestore, FieldValue } = require("firebase-admin/firestore");
const { createTeacherAccountHandler } = require("./src/teacher_accounts");

initializeApp();

exports.createTeacherAccount = onCall(
  { region: "us-central1" },
  createTeacherAccountHandler({
    auth: getAuth(),
    firestore: getFirestore(),
    serverTimestamp: () => FieldValue.serverTimestamp(),
  }),
);
