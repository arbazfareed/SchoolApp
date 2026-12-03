const { HttpsError } = require("firebase-functions/v2/https");

const DETAIL_LIMITS = {
  phone: 40, subject: 100, department: 100,
  qualification: 150, experience: 100, address: 300,
};

async function requireAdmin(request, firestore) {
  const callerUid = request.auth && request.auth.uid;
  if (!callerUid) throw new HttpsError("unauthenticated", "Sign in with an administrator account.");
  const direct = await firestore.doc(`users/${callerUid}`).get();
  let profile = direct.exists ? direct.data() : null;
  if (!profile) {
    const legacy = await firestore.collection("users").where("uid", "==", callerUid).limit(1).get();
    if (!legacy.empty) profile = legacy.docs[0].data();
  }
  if (!profile || profile.role !== "admin") {
    throw new HttpsError("permission-denied", "Only administrators can manage teacher accounts.");
  }
}

async function getTeacherTarget(data, firestore) {
  if (!data || typeof data !== "object" || Array.isArray(data) ||
      typeof data.teacherDocumentId !== "string" || !data.teacherDocumentId.trim() ||
      data.teacherDocumentId.includes("/")) {
    throw new HttpsError("invalid-argument", "A valid teacher profile ID is required.");
  }
  const ref = firestore.doc(`users/${data.teacherDocumentId.trim()}`);
  const snapshot = await ref.get();
  if (!snapshot.exists || snapshot.data()?.role !== "teacher") {
    throw new HttpsError("not-found", "The teacher profile was not found.");
  }
  const profile = snapshot.data();
  const uid = typeof profile.uid === "string" && profile.uid.trim()
    ? profile.uid.trim() : data.teacherDocumentId.trim();
  return { ref, profile, uid };
}

function normalizeTeacherProfileUpdate(data) {
  if (!data || typeof data !== "object" || Array.isArray(data)) {
    throw new HttpsError("invalid-argument", "Teacher profile changes are required.");
  }
  const allowed = new Set(["teacherDocumentId", "fullName", ...Object.keys(DETAIL_LIMITS)]);
  if (Object.keys(data).some((key) => !allowed.has(key))) {
    throw new HttpsError("invalid-argument", "Unexpected or protected teacher profile field.");
  }
  const fullName = typeof data.fullName === "string" ? data.fullName.trim() : "";
  if (fullName.length < 2 || fullName.length > 50) {
    throw new HttpsError("invalid-argument", "Teacher name must be between 2 and 50 characters.");
  }
  const additionalData = {};
  for (const [key, maxLength] of Object.entries(DETAIL_LIMITS)) {
    if (!Object.prototype.hasOwnProperty.call(data, key)) continue;
    const value = data[key];
    if (value == null) { additionalData[key] = ""; continue; }
    if (typeof value !== "string" || value.trim().length > maxLength) {
      throw new HttpsError("invalid-argument", `${key} must be text with at most ${maxLength} characters.`);
    }
    additionalData[key] = value.trim();
  }
  return { fullName, additionalData };
}

function updateTeacherProfileHandler({ firestore, auth }) {
  return async (request) => {
    await requireAdmin(request, firestore);
    const { ref, profile, uid } = await getTeacherTarget(request.data, firestore);
    const update = normalizeTeacherProfileUpdate(request.data);
    // Keep Auth display name consistent with the profile; restore it if the
    // Firestore update fails so the two stores do not silently diverge.
    const authUser = await auth.getUser(uid);
    try {
      await auth.updateUser(uid, { displayName: update.fullName });
      await ref.update({
        fullName: update.fullName,
        additionalData: { ...(profile.additionalData || {}), ...update.additionalData },
      });
    } catch (error) {
      try {
        await auth.updateUser(uid, { displayName: authUser.displayName || null });
      } catch (rollbackError) {
        console.error("Failed to restore teacher Auth display name after profile update failure", rollbackError);
      }
      if (error instanceof HttpsError) throw error;
      console.error("Teacher profile update failed", error);
      throw new HttpsError("internal", "Teacher profile could not be updated. No success was reported.");
    }
    return { uid, fullName: update.fullName };
  };
}

function setTeacherAccountDisabledHandler({ firestore, auth, serverTimestamp }) {
  return async (request) => {
    await requireAdmin(request, firestore);
    if (!request.data || typeof request.data.disabled !== "boolean" ||
        Object.keys(request.data).some((key) => !["teacherDocumentId", "disabled"].includes(key))) {
      throw new HttpsError("invalid-argument", "Choose whether to disable or reactivate this teacher account.");
    }
    const { ref, uid } = await getTeacherTarget(request.data, firestore);
    const authUser = await auth.getUser(uid);
    try {
      await auth.updateUser(uid, { disabled: request.data.disabled });
      await ref.update({
        accountDisabled: request.data.disabled,
        accountStatusUpdatedAt: serverTimestamp(),
      });
    } catch (error) {
      try {
        await auth.updateUser(uid, { disabled: authUser.disabled });
      } catch (rollbackError) {
        console.error("Failed to restore teacher Auth disabled state after profile update failure", rollbackError);
      }
      console.error("Teacher account status update failed", error);
      throw new HttpsError("internal", "Teacher account status could not be changed. Check Firebase Authentication before retrying.");
    }
    return { uid, disabled: request.data.disabled };
  };
}

module.exports = {
  updateTeacherProfileHandler,
  setTeacherAccountDisabledHandler,
  normalizeTeacherProfileUpdate,
};
