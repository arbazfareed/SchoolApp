const projectId = 'schoolapp-42aa5';
const authBase = 'http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1';
const firestoreBase = `http://127.0.0.1:8080/v1/projects/${projectId}/databases/(default)/documents`;
const password = 'SchoolE2E!2026';

const accounts = [
  { role: 'admin', email: 'e2e-admin@schoolapp.test', fullName: 'E2E Administrator' },
  { role: 'teacher', email: 'e2e-teacher@schoolapp.test', fullName: 'E2E Teacher' },
  { role: 'student', email: 'e2e-student@schoolapp.test', fullName: 'E2E Student' },
];

for (const account of accounts) {
  const response = await fetch(`${authBase}/accounts:signUp?key=fake-api-key`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({
      email: account.email,
      password,
      returnSecureToken: true,
    }),
  });
  const authResult = await response.json();
  if (!response.ok || !authResult.localId) {
    throw new Error(`Auth emulator fixture failed for ${account.role}: ${JSON.stringify(authResult)}`);
  }

  const profile = {
    fields: {
      fullName: { stringValue: account.fullName },
      email: { stringValue: account.email },
      role: { stringValue: account.role },
      createdAt: { timestampValue: new Date().toISOString() },
    },
  };
  const profileResponse = await fetch(
    `${firestoreBase}/users/${authResult.localId}`,
    {
      method: 'PATCH',
      headers: {
        'content-type': 'application/json',
        authorization: 'Bearer owner',
      },
      body: JSON.stringify(profile),
    },
  );
  const profileResult = await profileResponse.json();
  if (!profileResponse.ok) {
    throw new Error(`Firestore emulator profile seed failed for ${account.role}: ${JSON.stringify(profileResult)}`);
  }
  console.log(`Seeded isolated ${account.role} fixture (${account.email}).`);
}
