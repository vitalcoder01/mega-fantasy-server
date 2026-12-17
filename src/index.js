// Mega Fantasy Online — Fastify entry point.
// Endpoints: /health, /api/auth/*, /api/save/*, /api/chat/*, /api/mail/*
// WebSocket: /ws/chat, /ws/pvp
import "dotenv/config";
import Fastify from "fastify";
import cors from "@fastify/cors";
import websocket from "@fastify/websocket";
import { PrismaClient } from "@prisma/client";
import jwt from "jsonwebtoken";
import bcrypt from "bcryptjs";

const prisma = new PrismaClient();
const app = Fastify({ logger: { level: process.env.NODE_ENV === "production" ? "info" : "debug" } });

await app.register(cors, { origin: true });
await app.register(websocket);

// Serialize BigInt in JSON responses
app.setReplySerializer((payload) =>
  JSON.stringify(payload, (_k, v) => (typeof v === "bigint" ? v.toString() : v))
);

const SECRET = process.env.JWT_SECRET || "dev-insecure";

function sign(user) {
  return jwt.sign({ uid: user.id.toString(), un: user.username }, SECRET, { expiresIn: "7d" });
}
async function auth(req, reply) {
  const h = req.headers.authorization || "";
  const tok = h.startsWith("Bearer ") ? h.slice(7) : null;
  if (!tok) return reply.code(401).send({ error: "no-token" });
  try {
    const p = jwt.verify(tok, SECRET);
    req.userId = BigInt(p.uid);
    req.username = p.un;
  } catch {
    return reply.code(401).send({ error: "bad-token" });
  }
}

// --- Health ---
app.get("/health", async () => ({ ok: true, ts: new Date().toISOString() }));

// --- Auth ---
app.post("/api/auth/register", async (req, reply) => {
  const { username, password, trainerName } = req.body || {};
  if (!username || !password) return reply.code(400).send({ error: "missing" });
  if (!/^[A-Za-z0-9_]{3,32}$/.test(username)) return reply.code(400).send({ error: "bad-username" });
  if (password.length < 6) return reply.code(400).send({ error: "bad-password" });
  const exists = await prisma.user.findUnique({ where: { username } });
  if (exists) return reply.code(409).send({ error: "taken" });
  const user = await prisma.user.create({
    data: {
      username,
      passwordHash: await bcrypt.hash(password, 10),
      trainerName: trainerName || username,
    },
  });
  return { token: sign(user), user: { id: user.id.toString(), username, trainerName: user.trainerName } };
});

app.post("/api/auth/login", async (req, reply) => {
  const { username, password } = req.body || {};
  const user = await prisma.user.findUnique({ where: { username } });
  if (!user || !(await bcrypt.compare(password || "", user.passwordHash))) {
    return reply.code(401).send({ error: "bad-credentials" });
  }
  await prisma.user.update({ where: { id: user.id }, data: { lastSeenAt: new Date() } });
  return { token: sign(user), user: { id: user.id.toString(), username: user.username, trainerName: user.trainerName, vip: user.vip, level: user.level } };
});

// --- Cloud save ---
app.get("/api/save", { preHandler: auth }, async (req) => {
  const save = await prisma.save.findUnique({ where: { userId: req.userId } });
  return save ? { version: save.version, data: save.data, updatedAt: save.updatedAt } : { version: 4, data: null };
});

app.put("/api/save", { preHandler: auth }, async (req) => {
  const { version, data } = req.body || {};
  const save = await prisma.save.upsert({
    where: { userId: req.userId },
    update: { version: version || 4, data },
    create: { userId: req.userId, version: version || 4, data },
  });
  return { ok: true, updatedAt: save.updatedAt };
});

// --- Chat ---
app.get("/api/chat/:channel", async (req) => {
  const msgs = await prisma.chatMessage.findMany({
    where: { channel: req.params.channel },
    orderBy: { createdAt: "desc" },
    take: 100,
    include: { user: { select: { username: true, trainerName: true, vip: true } } },
  });
  return msgs.reverse();
});

app.post("/api/chat/:channel", { preHandler: auth }, async (req, reply) => {
  const { content } = req.body || {};
  if (!content || content.length > 500) return reply.code(400).send({ error: "bad-content" });
  const m = await prisma.chatMessage.create({
    data: { channel: req.params.channel, userId: req.userId, content },
  });
  return { ok: true, id: m.id.toString() };
});

// --- Mail ---
app.get("/api/mail", { preHandler: auth }, async (req) => {
  return prisma.mail.findMany({
    where: { toId: req.userId },
    orderBy: { createdAt: "desc" },
    take: 50,
  });
});

app.post("/api/mail/:id/claim", { preHandler: auth }, async (req, reply) => {
  const mail = await prisma.mail.findUnique({ where: { id: BigInt(req.params.id) } });
  if (!mail || mail.toId !== req.userId) return reply.code(404).send({ error: "not-found" });
  if (mail.claimedAt) return reply.code(409).send({ error: "already-claimed" });
  await prisma.mail.update({ where: { id: mail.id }, data: { claimedAt: new Date(), readAt: mail.readAt ?? new Date() } });
  return { ok: true, rewards: mail.rewards };
});

// --- WebSocket chat (minimal fan-out) ---
const wsClients = new Map(); // channel -> Set<socket>
app.register(async (f) => {
  f.get("/ws/chat/:channel", { websocket: true }, (socket, req) => {
    const ch = req.params.channel;
    if (!wsClients.has(ch)) wsClients.set(ch, new Set());
    wsClients.get(ch).add(socket);
    socket.on("close", () => wsClients.get(ch)?.delete(socket));
  });
});

async function broadcastChat(channel, payload) {
  const set = wsClients.get(channel);
  if (!set) return;
  const data = JSON.stringify(payload);
  for (const s of set) { try { s.send(data); } catch {} }
}
// Wire chat POST → broadcast
app.addHook("onResponse", async (req, reply) => {
  if (req.method === "POST" && req.url.startsWith("/api/chat/") && reply.statusCode === 200) {
    const ch = req.url.split("/")[3];
    broadcastChat(ch, { channel: ch, username: req.username, content: req.body?.content, at: Date.now() });
  }
});

const port = Number(process.env.PORT || 3000);
app.listen({ port, host: "0.0.0.0" })
  .then(() => app.log.info(`mega-fantasy-online listening on :${port}`))
  .catch((e) => { app.log.error(e); process.exit(1); });
