-- CreateTable
CREATE TABLE "users" (
    "id" BIGSERIAL NOT NULL,
    "username" VARCHAR(32) NOT NULL,
    "email" VARCHAR(255),
    "password_hash" VARCHAR(255) NOT NULL,
    "trainer_name" VARCHAR(32) NOT NULL,
    "vip" INTEGER NOT NULL DEFAULT 0,
    "level" INTEGER NOT NULL DEFAULT 1,
    "avatar" VARCHAR(64),
    "zone" INTEGER NOT NULL DEFAULT 1,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "last_seen_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "users_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "saves" (
    "user_id" BIGINT NOT NULL,
    "version" INTEGER NOT NULL DEFAULT 4,
    "data" JSONB NOT NULL,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "saves_pkey" PRIMARY KEY ("user_id")
);

-- CreateTable
CREATE TABLE "chat_messages" (
    "id" BIGSERIAL NOT NULL,
    "channel" VARCHAR(32) NOT NULL,
    "user_id" BIGINT NOT NULL,
    "content" VARCHAR(500) NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "chat_messages_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "mail" (
    "id" BIGSERIAL NOT NULL,
    "from_id" BIGINT,
    "to_id" BIGINT NOT NULL,
    "subject" VARCHAR(120) NOT NULL,
    "body" VARCHAR(2000) NOT NULL,
    "rewards" JSONB,
    "claimed_at" TIMESTAMP(3),
    "read_at" TIMESTAMP(3),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "expires_at" TIMESTAMP(3),

    CONSTRAINT "mail_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "auction_listings" (
    "id" BIGSERIAL NOT NULL,
    "seller_id" BIGINT NOT NULL,
    "item_type" VARCHAR(16) NOT NULL,
    "item_id" INTEGER NOT NULL,
    "qty" INTEGER NOT NULL DEFAULT 1,
    "start_price" INTEGER NOT NULL,
    "top_bid" INTEGER,
    "top_bidder_id" BIGINT,
    "status" VARCHAR(16) NOT NULL DEFAULT 'active',
    "payload" JSONB,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "expires_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "auction_listings_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "arena_ranks" (
    "user_id" BIGINT NOT NULL,
    "zone" INTEGER NOT NULL,
    "rank" INTEGER NOT NULL,
    "score" INTEGER NOT NULL DEFAULT 0,
    "defense_team" JSONB NOT NULL,
    "last_defend_at" TIMESTAMP(3),
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "arena_ranks_pkey" PRIMARY KEY ("user_id")
);

-- CreateTable
CREATE TABLE "pvp_matches" (
    "id" BIGSERIAL NOT NULL,
    "player_a_id" BIGINT NOT NULL,
    "player_b_id" BIGINT NOT NULL,
    "winner_id" BIGINT,
    "mode" VARCHAR(16) NOT NULL DEFAULT 'ranked',
    "replay" JSONB NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "pvp_matches_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "guilds" (
    "id" BIGSERIAL NOT NULL,
    "name" VARCHAR(32) NOT NULL,
    "leader_id" BIGINT NOT NULL,
    "level" INTEGER NOT NULL DEFAULT 1,
    "tech_levels" JSONB NOT NULL DEFAULT '{}',
    "building_lv" JSONB NOT NULL DEFAULT '{}',
    "bulletin" VARCHAR(500),
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "guilds_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "guild_members" (
    "user_id" BIGINT NOT NULL,
    "guild_id" BIGINT NOT NULL,
    "role" VARCHAR(16) NOT NULL DEFAULT 'member',
    "joined_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "weekly_contribution" INTEGER NOT NULL DEFAULT 0,

    CONSTRAINT "guild_members_pkey" PRIMARY KEY ("user_id")
);

-- CreateTable
CREATE TABLE "world_boss_state" (
    "id" BIGSERIAL NOT NULL,
    "boss_id" INTEGER NOT NULL,
    "zone" INTEGER NOT NULL,
    "current_hp" BIGINT NOT NULL,
    "max_hp" BIGINT NOT NULL,
    "started_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "ended_at" TIMESTAMP(3),
    "status" VARCHAR(16) NOT NULL DEFAULT 'alive',

    CONSTRAINT "world_boss_state_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "world_boss_contributions" (
    "id" BIGSERIAL NOT NULL,
    "boss_state_id" BIGINT NOT NULL,
    "user_id" BIGINT NOT NULL,
    "damage" BIGINT NOT NULL DEFAULT 0,
    "last_hit_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "world_boss_contributions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "event_claims" (
    "user_id" BIGINT NOT NULL,
    "event_key" VARCHAR(64) NOT NULL,
    "count" INTEGER NOT NULL DEFAULT 1,
    "last_claimed_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "event_claims_pkey" PRIMARY KEY ("user_id","event_key")
);

-- CreateIndex
CREATE UNIQUE INDEX "users_username_key" ON "users"("username");

-- CreateIndex
CREATE UNIQUE INDEX "users_email_key" ON "users"("email");

-- CreateIndex
CREATE INDEX "users_zone_level_idx" ON "users"("zone", "level");

-- CreateIndex
CREATE INDEX "chat_messages_channel_created_at_idx" ON "chat_messages"("channel", "created_at" DESC);

-- CreateIndex
CREATE INDEX "mail_to_id_read_at_created_at_idx" ON "mail"("to_id", "read_at", "created_at" DESC);

-- CreateIndex
CREATE INDEX "auction_listings_status_expires_at_idx" ON "auction_listings"("status", "expires_at");

-- CreateIndex
CREATE INDEX "auction_listings_item_type_item_id_status_idx" ON "auction_listings"("item_type", "item_id", "status");

-- CreateIndex
CREATE INDEX "arena_ranks_zone_score_idx" ON "arena_ranks"("zone", "score" DESC);

-- CreateIndex
CREATE UNIQUE INDEX "arena_ranks_zone_rank_key" ON "arena_ranks"("zone", "rank");

-- CreateIndex
CREATE INDEX "pvp_matches_player_a_id_created_at_idx" ON "pvp_matches"("player_a_id", "created_at" DESC);

-- CreateIndex
CREATE INDEX "pvp_matches_player_b_id_created_at_idx" ON "pvp_matches"("player_b_id", "created_at" DESC);

-- CreateIndex
CREATE UNIQUE INDEX "guilds_name_key" ON "guilds"("name");

-- CreateIndex
CREATE INDEX "guild_members_guild_id_role_idx" ON "guild_members"("guild_id", "role");

-- CreateIndex
CREATE INDEX "world_boss_state_zone_status_started_at_idx" ON "world_boss_state"("zone", "status", "started_at" DESC);

-- CreateIndex
CREATE INDEX "world_boss_contributions_boss_state_id_damage_idx" ON "world_boss_contributions"("boss_state_id", "damage" DESC);

-- CreateIndex
CREATE UNIQUE INDEX "world_boss_contributions_boss_state_id_user_id_key" ON "world_boss_contributions"("boss_state_id", "user_id");

-- AddForeignKey
ALTER TABLE "saves" ADD CONSTRAINT "saves_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "chat_messages" ADD CONSTRAINT "chat_messages_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "mail" ADD CONSTRAINT "mail_from_id_fkey" FOREIGN KEY ("from_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "mail" ADD CONSTRAINT "mail_to_id_fkey" FOREIGN KEY ("to_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "auction_listings" ADD CONSTRAINT "auction_listings_seller_id_fkey" FOREIGN KEY ("seller_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "auction_listings" ADD CONSTRAINT "auction_listings_top_bidder_id_fkey" FOREIGN KEY ("top_bidder_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "arena_ranks" ADD CONSTRAINT "arena_ranks_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "pvp_matches" ADD CONSTRAINT "pvp_matches_player_a_id_fkey" FOREIGN KEY ("player_a_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "pvp_matches" ADD CONSTRAINT "pvp_matches_player_b_id_fkey" FOREIGN KEY ("player_b_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "guild_members" ADD CONSTRAINT "guild_members_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "guild_members" ADD CONSTRAINT "guild_members_guild_id_fkey" FOREIGN KEY ("guild_id") REFERENCES "guilds"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "world_boss_contributions" ADD CONSTRAINT "world_boss_contributions_boss_state_id_fkey" FOREIGN KEY ("boss_state_id") REFERENCES "world_boss_state"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "world_boss_contributions" ADD CONSTRAINT "world_boss_contributions_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "event_claims" ADD CONSTRAINT "event_claims_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;
