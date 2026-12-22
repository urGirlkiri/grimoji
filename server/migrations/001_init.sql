CREATE TABLE IF NOT EXISTS
    players (
        id uuid PRIMARY KEY DEFAULT gen_random_uuid (),
        device_id TEXT UNIQUE NOT NULL,
        display_name TEXT,
        avatar_id TEXT,
        created_at timestamptz NOT NULL DEFAULT now()
    );

CREATE TABLE IF NOT EXISTS
    sessions (
        id uuid PRIMARY KEY DEFAULT gen_random_uuid (),
        player_id uuid NOT NULL REFERENCES players (id) ON DELETE CASCADE,
        refresh_hash text NOT NULL,
        expires_at timestamptz NOT NULL,
        revoked_at timestamptz,
        created_at timestamptz NOT NULL DEFAULT now()
    );