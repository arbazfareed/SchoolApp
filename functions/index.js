const { onCall } = require("firebase-functions/v2/https");
const { initializeApp } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");
const { getFirestore, FieldValue } = require("firebase-admin/firestore");
const { createTeacherAccountHandler } = require("./src/teacher_accounts");
const {
  updateTeacherProfileHandler,
  setTeacherAccountDisabledHandler,
} = require("./src/teacher_management");

initializeApp();

const auth = getAuth();
const firestore = getFirestore();

exports.createTeacherAccount = onCall(
  { region: "us-central1" },
  createTeacherAccountHandler({
    auth,
    firestore,
    serverTimestamp: () => FieldValue.serverTimestamp(),
  }),
);

exports.updateTeacherProfile = onCall(
  { region: "us-central1" },
  updateTeacherProfileHandler({ auth, firestore }),
);

exports.setTeacherAccountDisabled = onCall(
  { region: "us-central1" },
  setTeacherAccountDisabledHandler({
    auth,
    firestore,
    serverTimestamp: () => FieldValue.serverTimestamp(),
  }),
);
