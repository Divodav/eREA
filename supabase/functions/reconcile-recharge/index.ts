import { HttpError, json, serve, user } from "../_shared/server.ts";
import { findRecharge, reconcile } from "../_shared/flexpaie.ts";
serve(async (req) => {
  const { id, scoped } = await user(req);
  const input = await json(req);
  const intent = await findRecharge(input.id);
  if (intent.pro_id !== id) {
    const { data } = await scoped.rpc("admin_access");
    if (!["super_admin", "finance"].includes(data)) {
      throw new HttpError(403, "Accès refusé.");
    }
  }
  if (["success", "failed"].includes(intent.status)) return intent;
  return reconcile(intent);
});
