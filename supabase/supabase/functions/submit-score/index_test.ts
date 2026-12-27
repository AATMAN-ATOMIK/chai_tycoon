// Deno unit test for submit-score anonymous JWT rejection and score formula.
// Run with: deno test supabase/supabase/functions/submit-score/index_test.ts

import {
  computeLifetimeScore,
  isAnonymousJwtPayload,
  isAnonymousUser,
} from "./index.ts";

function makeJwt(payload: Record<string, unknown>): string {
  const header = btoa(JSON.stringify({ alg: "HS256", typ: "JWT" }));
  const body = btoa(JSON.stringify(payload))
    .replace(/\+/g, "-")
    .replace(/\//g, "_")
    .replace(/=+$/, "");
  return `${header}.${body}.sig`;
}

Deno.test("rejects anonymous JWT payload and user flag", () => {
  const anonJwt = makeJwt({ sub: "u1", is_anonymous: true });
  const realJwt = makeJwt({ sub: "u2", is_anonymous: false });

  if (!isAnonymousJwtPayload(anonJwt)) {
    throw new Error("Expected anonymous JWT payload to be detected");
  }
  if (isAnonymousJwtPayload(realJwt)) {
    throw new Error("Expected non-anonymous JWT payload to pass");
  }
  if (!isAnonymousUser({ is_anonymous: true }, realJwt)) {
    throw new Error("Expected user.is_anonymous=true to be rejected");
  }
  if (!isAnonymousUser({ is_anonymous: false }, anonJwt)) {
    throw new Error("Expected JWT is_anonymous=true to be rejected");
  }
  if (isAnonymousUser({ is_anonymous: false }, realJwt)) {
    throw new Error("Expected real user + JWT to be accepted");
  }
});

Deno.test("computeLifetimeScore matches Dart formula", () => {
  const cases: Array<[number, number]> = [
    [0, 0],
    [1, 0],
    [10, 1000],
    [1000, 3000],
    [1e6, 6000],
  ];
  for (const [coins, expected] of cases) {
    const actual = computeLifetimeScore(coins);
    if (actual !== expected) {
      throw new Error(`Expected ${expected} for ${coins}, got ${actual}`);
    }
  }
});
