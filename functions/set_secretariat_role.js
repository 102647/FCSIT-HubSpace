const {
  initializeApp,
  applicationDefault,
} = require("firebase-admin/app");

const { getAuth } = require("firebase-admin/auth");

// Initialize Firebase Admin
initializeApp({
  credential: applicationDefault(),
  projectId: "fcsit-hubspace",
});

// ==========================================
// ASSIGN SECRETARIAT ROLE
// ==========================================

async function setSecretariatRole() {
  try {
    const uid = process.env.SECRETARIAT_UID;

    if (!uid) {
      throw new Error(
        "SECRETARIAT_UID environment variable is required."
      );
    }

    // Retrieve the Firebase Authentication user
    const user = await getAuth().getUser(uid);

    // Preserve existing custom claims
    const existingClaims = user.customClaims || {};

    // Assign secretariat permission
    await getAuth().setCustomUserClaims(uid, {
      ...existingClaims,
      secretariat: true,
    });

    console.log(
      "Secretariat permission assigned successfully."
    );

  } catch (error) {
    console.error(
      "Error assigning secretariat role:",
      error
    );

    process.exitCode = 1;
  }
}

setSecretariatRole();
