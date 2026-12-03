const { HttpsError } = require("firebase-functions/v2/https");

const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

function normalizeTeacherInput(data) {
  if (!data || typeof data !== "object" || Array.isArray(data)) {
    throw new HttpsError("invalid-argument", "Teacher details are required.");
  }
  const allowedKeys = new Set(["fullName", "email", "temporaryPassword", "phone", "subject", "department", "qualification", "experience", "address"]);
  if (Object.keys(data).some((key) => !allowedKeys.has(key))) {
    throw new HttpsError("invalid-argument", "Unexpected teacher account field.");
  }
  const fullName = typeof data.fullName === "string" ? data.fullName.trim() : "";
  const email = typeof data.email === "string" ? data.email.trim().toLowerCase() : "";
  const password = typeof data.temporaryPassword === "string" ? data.temporaryPassword : "";
  if (fullName.length < 2 || fullName.length > 50) {
    throw new HttpsError("invalid-argument", "Teacher name must be between 2 and 50 characters.");
  }
  if (!EMAIL_PATTERN.test(email) || email.length > 254) {
    throw new HttpsError("invalid-argument", "Enter a valid teacher email address.");
  }
  if (password.length < 8 || password.length > 128) {
    throw new HttpsError("invalid-argument", "Temporary password must be between 8 and 128 characters.");
  }

  const additionalData = {};
  const limits = { phone: 40, subject: 100, department: 100, qualification: 150, experience: 100, address: 300 };
  for (const [key, maxLength] of Object.entries(limits)) {
    const value = data[key];
    if (value == null || value === "") continue;
    if (typeof value !== "string" || value.trim().length > maxLength) {
      throw new HttpsError("invalid-argument", `${key} must be text with at most ${maxLength} characters.`);
    }
    additionalData[key] = value.trim();
  }
  return { fullName, email, password, additionalData };
}

function createTeacherAccountHandler({ auth, firestore, serverTimestamp }) {
  return async (request) => {
    const callerUid = request.auth && request.auth.uid;
    if (!callerUid) throw new HttpsError("unauthenticated", "Sign in with an administrator account.");

    const directCallerProfile = await firestore.doc(`users/${callerUid}`).get();
    let callerProfileData = directCallerProfile.exists ? directCallerProfile.data() : null;
    // Backward compatibility: older admin profiles may use an auto-generated
    // document ID and store the Firebase Auth UID in a separate uid field.
    if (!callerProfileData) {
      const legacyProfiles = await firestore.collection("users")
        .where("uid", "==", callerUid)
        .limit(1)
        .get();
      if (!legacyProfiles.empty) callerProfileData = legacyProfiles.docs[0].data();
    }
    if (!callerProfileData || callerProfileData.role !== "admin") {
      throw new HttpsError("permission-denied", "Only administrators can create teacher accounts.");
    }

    const input = normalizeTeacherInput(request.data);
    let createdUser;
    try {
      createdUser = await auth.createUser({
        email: input.email,
        password: input.password,
        displayName: input.fullName,
        emailVerified: false,
        disabled: false,
      });
      const profile = {
        uid: createdUser.uid,
        fullName: input.fullName,
        email: input.email,
        role: "teacher",
        createdAt: serverTimestamp(),
        lastLoginAt: null,
        additionalData: input.additionalData,
      };
      await firestore.doc(`users/${createdUser.uid}`).create(profile);
      return { uid: createdUser.uid, email: input.email, fullName: input.fullName };
    } catch (error) {
      let rollbackFailed = false;
      if (createdUser) {
        try {
          await auth.deleteUser(createdUser.uid);
        } catch (cleanupError) {
          rollbackFailed = true;
          console.error("Failed to roll back newly created teacher Auth user", cleanupError);
        }
      }
      if (error instanceof HttpsError) throw error;
      if (error.code === "auth/email-already-exists") {
        throw new HttpsError("already-exists", "An account already exists for this email.");
      }
      if (error.code === "auth/invalid-password") {
        throw new HttpsError("invalid-argument", "The temporary password does not meet Firebase Authentication password requirements.");
      }
      console.error("Teacher account provisioning failed", error);
      throw new HttpsError(
        "internal",
        rollbackFailed
          ? "Teacher profile creation failed and the new Auth account could not be removed. Check Firebase Authentication before retrying."
          : "Teacher account could not be created. The new Auth account was rolled back.",
      );
    }
  };
}

module.exports = { createTeacherAccountHandler, normalizeTeacherInput };
