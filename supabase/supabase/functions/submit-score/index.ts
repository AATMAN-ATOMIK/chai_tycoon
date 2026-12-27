// Edge Function: submit-score
// Validates, rate-limits, checks plausibility, logs anomalies, and upserts
// leaderboard scores for `all_time` and all active seasonal boards using the
// service role key server-side only.

import { createClient } from "jsr:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const SCORE_SCALE = 1000;
const HARD_MAX_SCORE = 300000; // floor(log10(1e300) * 1000)

// Shared formula matching lib/features/game/domain/score_calculator.dart.
export function computeLifetimeScore(lifetimeCoins: number): number {
  if (!Number.isFinite(lifetimeCoins) || lifetimeCoins <= 1.0) {
    return 0;
  }
  const log10 = Math.log(lifetimeCoins) / Math.LN10;
  if (!Number.isFinite(log10) || log10 <= 0.0) {
    return 0;
  }
  const score = Math.floor(log10 * SCORE_SCALE + 1e-9);
  return Math.max(0, Math.min(HARD_MAX_SCORE, score));
}

function jsonResponse(
  body: Record<string, unknown>,
  status = 200,
  extraHeaders: Record<string, string> = {},
): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json", ...extraHeaders },
  });
}

function defaultDisplayName(userId: string): string {
  let hash = 0;
  for (let i = 0; i < userId.length; i++) {
    hash = ((hash << 5) - hash + userId.charCodeAt(i)) | 0;
  }
  const num = (Math.abs(hash) % 9000) + 1000;
  return `Chai Seller #${num}`;
}

interface ScoreLimits {
  max_score: number;
  min_submit_interval_seconds: number;
  max_score_increase_per_hour: number;
  initial_score_grace: number;
  max_franchise_increase_per_hour: number;
}

const DEFAULT_LIMITS: ScoreLimits = {
  max_score: HARD_MAX_SCORE,
  min_submit_interval_seconds: 60,
  max_score_increase_per_hour: 25000,
  initial_score_grace: 12000,
  max_franchise_increase_per_hour: 60,
};

// Defense-in-depth check rejecting anonymous JWTs even if dashboard toggle drifts.
export function isAnonymousJwtPayload(jwt: string): boolean {
  const parts = jwt.split(".");
  if (parts.length !== 3) return false;
  try {
    const padded = parts[1].replace(/-/g, "+").replace(/_/g, "/");
    const json = atob(padded.padEnd(Math.ceil(padded.length / 4) * 4, "="));
    const payload = JSON.parse(json) as Record<string, unknown>;
    return payload.is_anonymous === true;
  } catch {
    return false;
  }
}

export function isAnonymousUser(
  user: { is_anonymous?: boolean } | null | undefined,
  jwt: string,
): boolean {
  return user?.is_anonymous === true || isAnonymousJwtPayload(jwt);
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return jsonResponse({ error: "Method not allowed" }, 405);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

  if (!supabaseUrl || !supabaseAnonKey || !serviceRoleKey) {
    console.error("Missing required Supabase environment variables.");
    return jsonResponse({ error: "Server configuration error" }, 500);
  }

  const authHeader = req.headers.get("Authorization");
  if (!authHeader || !authHeader.startsWith("Bearer ")) {
    return jsonResponse({ error: "Missing authorization header" }, 401);
  }
  const jwt = authHeader.replace("Bearer ", "").trim();
  if (!jwt) {
    return jsonResponse({ error: "Invalid authorization token" }, 401);
  }

  // Verify caller JWT using anon client.
  const userClient = createClient(supabaseUrl, supabaseAnonKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: userData, error: userError } = await userClient.auth.getUser(
    jwt,
  );
  if (userError || !userData.user) {
    return jsonResponse({ error: "Unauthorized" }, 401);
  }
  if (isAnonymousUser(userData.user, jwt)) {
    return jsonResponse({ error: "Anonymous accounts are not allowed" }, 403);
  }
  const userId = userData.user.id;

  let body: Record<string, unknown>;
  try {
    const parsed = await req.json();
    if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
      return jsonResponse({ error: "Invalid JSON body" }, 400);
    }
    body = parsed as Record<string, unknown>;
  } catch {
    return jsonResponse({ error: "Malformed JSON body" }, 400);
  }

  const rawScore = body.score;
  const rawFranchise = body.franchise_count;
  const rawClientTimestamp = body.client_timestamp;

  const admin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  // Load tunable score limits.
  const { data: limitsRow } = await admin
    .from("score_limits")
    .select("*")
    .eq("id", "default")
    .maybeSingle();
  const limits: ScoreLimits = limitsRow
    ? {
        max_score: Number(limitsRow.max_score ?? DEFAULT_LIMITS.max_score),
        min_submit_interval_seconds: Number(
          limitsRow.min_submit_interval_seconds ??
            DEFAULT_LIMITS.min_submit_interval_seconds,
        ),
        max_score_increase_per_hour: Number(
          limitsRow.max_score_increase_per_hour ??
            DEFAULT_LIMITS.max_score_increase_per_hour,
        ),
        initial_score_grace: Number(
          limitsRow.initial_score_grace ?? DEFAULT_LIMITS.initial_score_grace,
        ),
        max_franchise_increase_per_hour: Number(
          limitsRow.max_franchise_increase_per_hour ??
            DEFAULT_LIMITS.max_franchise_increase_per_hour,
        ),
      }
    : DEFAULT_LIMITS;

  const logAnomaly = async (
    reason: string,
    extra: Record<string, unknown> = {},
  ) => {
    await admin.from("anomalies").insert({
      user_id: userId,
      season_id: "all_time",
      reason,
      submitted_score: Number.isFinite(rawScore) ? Math.trunc(Number(rawScore)) : null,
      submitted_franchise_count: Number.isFinite(rawFranchise)
        ? Math.trunc(Number(rawFranchise))
        : null,
      previous_score: (extra.previous_score as number | undefined) ?? null,
      elapsed_seconds: (extra.elapsed_seconds as number | undefined) ?? null,
      metadata: {
        client_timestamp: rawClientTimestamp ?? null,
        ...extra,
      },
    });
  };

  // Strict integer and range validation.
  if (
    typeof rawScore !== "number" ||
    !Number.isInteger(rawScore) ||
    rawScore < 0 ||
    rawScore > limits.max_score
  ) {
    await logAnomaly("invalid_score_range");
    return jsonResponse({ error: "Score must be an integer within valid range" }, 400);
  }
  if (
    typeof rawFranchise !== "number" ||
    !Number.isInteger(rawFranchise) ||
    rawFranchise < 0 ||
    rawFranchise > 1_000_000
  ) {
    await logAnomaly("invalid_franchise_count");
    return jsonResponse(
      { error: "franchise_count must be a non-negative integer" },
      400,
    );
  }

  const submittedScore = rawScore;
  const submittedFranchise = rawFranchise;
  const serverNow = new Date();
  const serverNowIso = serverNow.toISOString();

  // Check previous all_time score for rate limiting and plausibility.
  const { data: existingAllTime } = await admin
    .from("leaderboard_scores")
    .select("lifetime_score, franchise_count, updated_at")
    .eq("season_id", "all_time")
    .eq("user_id", userId)
    .maybeSingle();

  if (existingAllTime) {
    const prevTime = Date.parse(existingAllTime.updated_at);
    const elapsedSeconds = Number.isFinite(prevTime)
      ? Math.max(0, (serverNow.getTime() - prevTime) / 1000)
      : limits.min_submit_interval_seconds;

    // Rate limit per user.
    if (elapsedSeconds < limits.min_submit_interval_seconds) {
      const retryAfter = Math.ceil(
        limits.min_submit_interval_seconds - elapsedSeconds,
      );
      return jsonResponse(
        { error: "Rate limited", retry_after_seconds: retryAfter },
        429,
        { "Retry-After": String(retryAfter) },
      );
    }

    const prevScore = Number(existingAllTime.lifetime_score);
    const prevFranchise = Number(existingAllTime.franchise_count);
    const elapsedHours = Math.max(elapsedSeconds / 3600, 1 / 60);
    const maxScoreDelta = Math.ceil(
      limits.max_score_increase_per_hour * elapsedHours + 1500,
    );
    const maxFranchiseDelta = Math.ceil(
      limits.max_franchise_increase_per_hour * elapsedHours + 2,
    );

    const scoreDelta = submittedScore - prevScore;
    const franchiseDelta = submittedFranchise - prevFranchise;

    if (scoreDelta > maxScoreDelta) {
      await logAnomaly("score_increase_exceeds_limit", {
        previous_score: prevScore,
        elapsed_seconds: elapsedSeconds,
        max_allowed_delta: maxScoreDelta,
        actual_delta: scoreDelta,
      });
      return jsonResponse({ error: "Score rejected as implausible" }, 422);
    }

    if (franchiseDelta > maxFranchiseDelta) {
      await logAnomaly("franchise_increase_exceeds_limit", {
        previous_score: prevScore,
        previous_franchise: prevFranchise,
        elapsed_seconds: elapsedSeconds,
        max_allowed_delta: maxFranchiseDelta,
        actual_delta: franchiseDelta,
      });
      return jsonResponse({ error: "Franchise count rejected as implausible" }, 422);
    }
  } else if (submittedScore > limits.initial_score_grace) {
    await logAnomaly("initial_score_exceeds_grace", {
      previous_score: 0,
      initial_score_grace: limits.initial_score_grace,
    });
    return jsonResponse({ error: "Initial score rejected as implausible" }, 422);
  }

  // Ensure a public profile exists with default `Chai Seller #1234` name.
  const { data: existingProfile } = await admin
    .from("profiles")
    .select("user_id")
    .eq("user_id", userId)
    .maybeSingle();

  if (!existingProfile) {
    const baseName = defaultDisplayName(userId);
    const { error: profileErr } = await admin.from("profiles").insert({
      user_id: userId,
      display_name: baseName,
    });
    if (profileErr && profileErr.code === "23505") {
      await admin.from("profiles").insert({
        user_id: userId,
        display_name: `${baseName}-${userId.slice(0, 4)}`,
      });
    }
  }

  // Fetch all active seasons (includes `all_time` and current weekly/monthly).
  const { data: activeSeasons, error: seasonsError } = await admin
    .from("seasons")
    .select("id")
    .eq("is_active", true);

  if (seasonsError || !activeSeasons || activeSeasons.length === 0) {
    console.error("Failed to fetch active seasons", seasonsError);
    return jsonResponse({ error: "No active seasons available" }, 500);
  }

  const seasonIds: string[] = [];
  for (const season of activeSeasons) {
    const seasonId = String(season.id);
    const { data: currentRow } = await admin
      .from("leaderboard_scores")
      .select("lifetime_score, franchise_count")
      .eq("season_id", seasonId)
      .eq("user_id", userId)
      .maybeSingle();

    // Never decrease score or franchise count within a season.
    const nextScore = currentRow
      ? Math.max(Number(currentRow.lifetime_score), submittedScore)
      : submittedScore;
    const nextFranchise = currentRow
      ? Math.max(Number(currentRow.franchise_count), submittedFranchise)
      : submittedFranchise;

    const { error: upsertError } = await admin
      .from("leaderboard_scores")
      .upsert(
        {
          season_id: seasonId,
          user_id: userId,
          lifetime_score: nextScore,
          franchise_count: nextFranchise,
          updated_at: serverNowIso,
        },
        { onConflict: "season_id,user_id" },
      );

    if (upsertError) {
      console.error("Failed to upsert score", { seasonId, upsertError });
      return jsonResponse({ error: "Failed to save score" }, 500);
    }
    seasonIds.push(seasonId);
  }

  return jsonResponse({
    accepted: true,
    seasons: seasonIds,
    lifetime_score: submittedScore,
    franchise_count: submittedFranchise,
    server_time: serverNowIso,
  });
});
