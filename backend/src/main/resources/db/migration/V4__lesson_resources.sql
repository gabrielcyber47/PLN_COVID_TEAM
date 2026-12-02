ALTER TABLE lessons
    ADD COLUMN video_url TEXT,
    ADD COLUMN materials_url TEXT;

UPDATE users
SET level = 1 + (xp / 100);

CREATE INDEX idx_users_visible_ranking_xp
    ON users (xp DESC, id ASC)
    WHERE ranking_opt_out = FALSE;
