const { initializeApp, cert, deleteApp } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");

// Load the Firebase service account credentials.
const serviceAccount = require("./serviceAccountKey.json");

const examinerEmail = process.argv[2];

async function setExaminerClaim() {
  let app;

  try {
    // Validate the Examiner email.
    if (!examinerEmail) {
      throw new Error("Please provide the Examiner email.");
    }

    // Verify that the credentials belong to our Firebase project.
    if (serviceAccount.project_id !== "driving-theory-mock-exam") {
      throw new Error("The service account belongs to another project.");
    }

    // Initialize Firebase Admin SDK.
    app = initializeApp({
      credential: cert(serviceAccount),
    });

    // Get Firebase Authentication for this project.
    const auth = getAuth(app);

    // Find the existing Examiner account.
    const user = await auth.getUserByEmail(examinerEmail);

    // Preserve existing custom claims.
    const existingClaims = user.customClaims || {};

    // Assign the Examiner role.
    await auth.setCustomUserClaims(user.uid, {
      ...existingClaims,
      role: "examiner",
    });

    console.log("Examiner role assigned successfully!");
    console.log("Email:", user.email);
    console.log("UID:", user.uid);
    console.log("Role: examiner");
  } catch (error) {
    console.error("Failed to assign Examiner role:", error.message);
    process.exitCode = 1;
  } finally {
    // Close the Firebase Admin app if initialization succeeded.
    if (app) {
      await deleteApp(app);
    }
  }
}

setExaminerClaim();
