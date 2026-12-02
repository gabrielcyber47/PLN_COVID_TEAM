ALTER TABLE users
    ADD COLUMN google_sub VARCHAR(255) UNIQUE,
    ADD COLUMN picture_url VARCHAR(500),
    ALTER COLUMN password_hash DROP NOT NULL;
