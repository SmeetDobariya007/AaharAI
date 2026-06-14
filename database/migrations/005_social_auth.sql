-- Migration 005: Social login (Google / Apple) support
--
-- Social users have no password, so password_hash must allow NULL.
-- We track which provider issued the identity and its stable subject id.

ALTER TABLE Users ALTER COLUMN password_hash DROP NOT NULL;

ALTER TABLE Users ADD COLUMN IF NOT EXISTS auth_provider  VARCHAR(20) DEFAULT 'email';  -- email | google | apple
ALTER TABLE Users ADD COLUMN IF NOT EXISTS provider_sub   VARCHAR(255);                  -- provider's stable user id
ALTER TABLE Users ADD COLUMN IF NOT EXISTS avatar_url     TEXT;
ALTER TABLE Users ADD COLUMN IF NOT EXISTS email_verified BOOLEAN DEFAULT FALSE;

-- One identity per (provider, subject). Partial index so multiple email/password
-- users (provider_sub IS NULL) don't collide.
CREATE UNIQUE INDEX IF NOT EXISTS idx_users_provider
    ON Users(auth_provider, provider_sub)
    WHERE provider_sub IS NOT NULL;

-- Existing rows are email/password accounts.
UPDATE Users SET auth_provider = 'email' WHERE auth_provider IS NULL;

SELECT 'Migration 005 completed' AS status,
       (SELECT count(*) FROM Users WHERE auth_provider = 'email')  AS email_users,
       (SELECT count(*) FROM Users WHERE auth_provider = 'google') AS google_users;
