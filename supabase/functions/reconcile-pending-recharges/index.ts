import { admin, HttpError, serve } from "../_shared/server.ts";
import { reconcile } from "../_shared/flexpaie.ts";

const ROLLOUT_START = "2026-11-23T00:00:00.000Z";
const MAX_BATCH_SIZE = 25;

function secureMatch(actual: string, expected: string): boolean {
  const left = new TextEncoder().encode(actual);
  const right = new TextEncoder().encode(expected);
  let mismatch = left.length ^ right.length;
  const length = Math.max(left.length, right.length);
  for (let index = 0; index < length; index += 1) {
    mismatch |= (left[index] ?? 0) ^ (right[index] ?? 0);
  }
  return mismatch === 0;
}

serve(async (req) => {
  const expected = Deno.env.get("EREA_RECHARGE_CRON_SECRET");
  if (
    !expected ||
    !secureMatch(req.headers.get("x-erea-recharge-secret") ?? "", expected)
  ) {
    throw new HttpError(401, "Accès refusé.");
  }

  const cutoff = new Date(Date.now() - 60_000).toISOString();
  const { data, error } = await admin
    .from("recharge_requests")
    .select("*")
    .eq("currency", "CDF")
    .in("status", ["pending", "unknown"])
    .not("flexpaie_reference", "is", null)
    .gte("created_at", ROLLOUT_START)
    .lte("updated_at", cutoff)
    .order("created_at", { ascending: true })
    .limit(MAX_BATCH_SIZE);

  if (error) {
    throw new HttpError(
      500,
      "Le rapprochement des paiements est momentanément indisponible.",
    );
  }

  let credited = 0;
  let unresolved = 0;
  let errors = 0;
  for (const recharge of data ?? []) {
    try {
      const settled = await reconcile(recharge);
      if (settled.status === "success") credited += 1;
      else unresolved += 1;
    } catch {
      // Continue the batch; the next scheduled run will retry this reference.
      errors += 1;
    }
  }

  return { ok: true, checked: data?.length ?? 0, credited, unresolved, errors };
});
