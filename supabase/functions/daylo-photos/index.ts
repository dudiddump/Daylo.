import { createClient } from "npm:@supabase/supabase-js@2.49.4";
import { decodeProtectedHeader, importX509, jwtVerify } from "npm:jose@5.9.6";

const PROJECT = "daylo-3f0a0";
// Firebase web API key is a public app identifier, not an admin credential.
const FIREBASE_WEB_KEY = "AIzaSyCNwI3VghtCFWyjQ0q0OTy_3eZR_ZkBqlA";
const CERT_URL = "https://www.googleapis.com/robot/v1/metadata/x509/securetoken@system.gserviceaccount.com";
const bucket = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, {
  auth: { persistSession: false, autoRefreshToken: false },
}).storage.from("daylo-private-photos");

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type",
  "Access-Control-Allow-Methods": "GET, PUT, DELETE, OPTIONS",
  "Cache-Control": "no-store",
  "X-Content-Type-Options": "nosniff",
};
const response = (status: number, message?: string) =>
  new Response(message ?? null, { status, headers: cors });
let certs: Record<string, string> = {};
let certExpiry = 0;

async function identity(req: Request) {
  const match = /^Bearer ([^\s]+)$/.exec(req.headers.get("authorization") ?? "");
  if (!match || match[1].length > 10000) throw new Error("Unauthorized");
  const token = match[1];
  const { kid, alg } = decodeProtectedHeader(token);
  if (alg !== "RS256" || !kid) throw new Error("Unauthorized");
  if (Date.now() >= certExpiry) {
    const result = await fetch(CERT_URL, { signal: AbortSignal.timeout(10000) });
    if (!result.ok) throw new Error("Certificate service unavailable");
    certs = await result.json();
    const age = Number(/max-age=(\d+)/.exec(result.headers.get("cache-control") ?? "")?.[1] ?? 60);
    certExpiry = Date.now() + Math.min(age, 3600) * 1000;
  }
  if (!Object.hasOwn(certs, kid)) throw new Error("Unauthorized");
  const key = await importX509(certs[kid], "RS256");
  const { payload } = await jwtVerify(token, key, {
    issuer: "https://securetoken.google.com/" + PROJECT,
    audience: PROJECT, algorithms: ["RS256"],
    requiredClaims: ["exp", "iat", "sub", "auth_time"],
  });
  const now = Math.floor(Date.now() / 1000);
  const uid = payload.sub;
  if (!uid || !/^[A-Za-z0-9_-]{1,128}$/.test(uid) ||
      payload.aud !== PROJECT || typeof payload.iat !== "number" ||
      payload.iat > now || typeof payload.auth_time !== "number" ||
      payload.auth_time > now || payload.auth_time > payload.iat ||
      (payload.firebase as { sign_in_provider?: string } | undefined)?.sign_in_provider === "anonymous") {
    throw new Error("Unauthorized");
  }
  // Check that the Firebase account still exists and is not disabled/revoked.
  const lookup = await fetch(
    "https://identitytoolkit.googleapis.com/v1/accounts:lookup?key=" + encodeURIComponent(FIREBASE_WEB_KEY),
    { method: "POST", headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ idToken: token }), signal: AbortSignal.timeout(10000) },
  );
  if (!lookup.ok) throw new Error("Unauthorized");
  const account = (await lookup.json()).users?.[0];
  if (account?.localId !== uid || account.disabled === true ||
      (account.validSince && Number(account.validSince) > payload.auth_time)) {
    throw new Error("Unauthorized");
  }
  return { uid, authTime: payload.auth_time, token };
}

function imageBytes(b: Uint8Array) {
  const at = (start: number, str: string) =>
    [...str].every((c, i) => b[start + i] === c.charCodeAt(0));
  return b.length >= 12 && (
    (b[0] === 255 && b[1] === 216 && b[2] === 255) ||
    (b[0] === 137 && at(1, "PNG") && b[4] === 13 && b[5] === 10 && b[6] === 26 && b[7] === 10) ||
    at(0, "GIF87a") || at(0, "GIF89a") ||
    (at(0, "RIFF") && at(8, "WEBP")) || at(0, "BM") ||
    (at(4, "ftyp") && ["heic", "heix", "mif1", "avif"].some(x => at(8, x)))
  );
}
async function boundedBody(req: Request, limit: number) {
  const reader = req.body?.getReader();
  if (!reader) return null;
  const chunks: Uint8Array[] = [];
  let size = 0;
  try {
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      size += value.byteLength;
      if (size > limit) { await reader.cancel(); return null; }
      chunks.push(value);
    }
  } finally { reader.releaseLock(); }
  const bytes = new Uint8Array(size);
  let offset = 0;
  for (const chunk of chunks) { bytes.set(chunk, offset); offset += chunk.length; }
  return bytes;
}
function missing(error: { statusCode?: string; message: string }) {
  return String(error.statusCode) === "404" || /^object not found$/i.test(error.message);
}
function duplicate(error: { statusCode?: string; message: string }) {
  return String(error.statusCode) === "409" || /already exists|duplicate/i.test(error.message);
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return response(204);
  if (!["GET", "PUT", "DELETE"].includes(req.method)) return response(405);
  let user;
  try { user = await identity(req); }
  catch { return response(401, "Invalid or expired DAYLO session."); }

  const query = new URL(req.url).searchParams;
  const id = query.get("id") ?? "";
  try {
    if (id === "all" && req.method === "DELETE") {
      if (Math.floor(Date.now() / 1000) - user.authTime > 300) return response(403, "Recent sign-in required.");
      // Flat per-user namespace; delete in batches, never another user's path.
      for (let page = 0; page < 100; page++) {
        const { data, error } = await bucket.list(user.uid, { limit: 100, offset: 0 });
        if (error) throw error;
        if (!data?.length) return response(204);
        const { error: removeError } = await bucket.remove(data.map(file => user.uid + "/" + file.name));
        if (removeError) throw removeError;
      }
      return response(503, "More files remain; retry deletion.");
    }
    const avatar = id === "avatar";
    if (!avatar && !/^[A-Za-z0-9]{20}$/.test(id)) return response(400, "Invalid photo ID.");
    const path = user.uid + "/" + id;
    if (req.method === "PUT" || (avatar && req.method === "DELETE")) {
      // Respect the existing Firestore deletion lock, using the caller's own
      // Firebase token (not a privileged Firestore credential).
      const profile = await fetch(
        "https://firestore.googleapis.com/v1/projects/" + PROJECT +
        "/databases/(default)/documents/users/" + encodeURIComponent(user.uid) +
        "?mask.fieldPaths=deletionPending",
        { headers: { Authorization: "Bearer " + user.token }, signal: AbortSignal.timeout(10000) },
      );
      if (!profile.ok) return response(403, "DAYLO profile unavailable.");
      if ((await profile.json()).fields?.deletionPending?.booleanValue === true)
        return response(403, "Account deletion in progress.");
    }
    if (req.method === "GET") {
      const { data, error } = await bucket.download(path);
      if (error) return missing(error) ? response(404) : response(503, "Photo unavailable.");
      if (avatar && data.size === 1) return response(410);
      return new Response(data, { headers: { ...cors, "Content-Type": "application/octet-stream" } });
    }
    if (req.method === "PUT") {
      const limit = avatar ? 512 * 1024 : 2 * 1024 * 1024;
      const bytes = await boundedBody(req, limit);
      if (!bytes) return response(413, "Photo too large.");
      if (!imageBytes(bytes)) return response(415, "Unsupported image.");
      const migrate = query.get("migrate") === "1";
      const { error } = await bucket.upload(path, bytes, {
        contentType: "application/octet-stream", cacheControl: "0",
        upsert: avatar && !migrate,
      });
      if (error) return duplicate(error) ? response(409) : response(503, "Upload failed. Please retry.");
      return response(201);
    }
    // Keep an avatar tombstone to prevent stale devices from restoring a deleted photo.
    const result = avatar
      ? await bucket.upload(path, new Uint8Array([0]), {
          contentType: "application/octet-stream", cacheControl: "0", upsert: true,
        })
      : await bucket.remove([path]);
    if (result.error && !missing(result.error)) return response(503, "Delete failed. Please retry.");
    return response(204);
  } catch {
    return response(503, "Photo service unavailable. Please retry.");
  }
});
