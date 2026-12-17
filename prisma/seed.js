// Mega Fantasy seed — creates a GM user and a handful of system mails / chat messages
// so the online UI has something to show on first connect.
import "dotenv/config";
import { PrismaClient } from "@prisma/client";
import bcrypt from "bcryptjs";

const prisma = new PrismaClient();

async function main() {
  console.log("seeding mega-fantasy-online...");

  // GM test account
  const gmHash = await bcrypt.hash("testgm_please_change", 10);
  const gm = await prisma.user.upsert({
    where: { username: "TestGM" },
    update: { vip: 15, level: 82, zone: 1 },
    create: {
      username: "TestGM",
      email: null,
      passwordHash: gmHash,
      trainerName: "TestGM",
      vip: 15,
      level: 82,
      zone: 1,
      avatar: "ash_default",
    },
  });
  console.log("  gm user:", gm.id.toString(), gm.username);

  // Empty save blob so the client has something to merge against
  await prisma.save.upsert({
    where: { userId: gm.id },
    update: {},
    create: { userId: gm.id, version: 4, data: { account: "test_gm", seeded_at: new Date().toISOString() } },
  });

  // 3 system chat messages for the world channel
  const chatSeeds = [
    { channel: "world", content: "[System] Welcome to Mega Fantasy Online!" },
    { channel: "world", content: "[System] Zone 1 now open. Challenge the Legion Trial for daily rewards." },
    { channel: "world", content: "[System] Scheduled world boss at 20:00 server time." },
  ];
  for (const m of chatSeeds) {
    await prisma.chatMessage.create({ data: { userId: gm.id, ...m } });
  }
  console.log(`  chat messages seeded: ${chatSeeds.length}`);

  // One welcome mail from system with starter rewards
  await prisma.mail.create({
    data: {
      fromId: null,
      toId: gm.id,
      subject: "Welcome to Mega Fantasy Online",
      body: "Your trainer account is ready. Claim your starter pack to begin.",
      rewards: [
        { kind: "gold", qty: 10000 },
        { kind: "diamonds", qty: 500 },
        { kind: "stamina", qty: 120 },
      ],
      expiresAt: new Date(Date.now() + 1000 * 60 * 60 * 24 * 30),
    },
  });

  const counts = {
    users: await prisma.user.count(),
    saves: await prisma.save.count(),
    chats: await prisma.chatMessage.count(),
    mail: await prisma.mail.count(),
  };
  console.log("done:", counts);
}

main()
  .catch((e) => { console.error(e); process.exit(1); })
  .finally(async () => { await prisma.$disconnect(); });
