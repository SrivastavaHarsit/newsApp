-- Create schema namespace
CREATE SCHEMA IF NOT EXISTS news;

-- UUID generator (for unique IDs)
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- Article status enum (only allow these values)
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'article_status') THEN
    CREATE TYPE news.article_status AS ENUM ('NEW', 'NORMALIZED', 'FAILED');
  END IF;
END $$;

-- SOURCES table (news websites)
CREATE TABLE IF NOT EXISTS news.sources (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name         text NOT NULL,
  rss_url      text NOT NULL UNIQUE,
  region       text NULL,
  language     text NULL,
  created_at   timestamptz NOT NULL DEFAULT now(),

  CONSTRAINT sources_name_not_blank CHECK (length(btrim(name)) > 0),
  CONSTRAINT sources_rss_url_not_blank CHECK (length(btrim(rss_url)) > 0)
);

-- ARTICLES table (news articles)
CREATE TABLE IF NOT EXISTS news.articles (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  source_id      uuid NOT NULL REFERENCES news.sources(id) ON DELETE RESTRICT, -- Check Ki CASCADE kare ya ni

  title          text NOT NULL,
  snippet        text NULL,

  url            text NOT NULL,
  canonical_url  text NOT NULL,

  published_at   timestamptz NULL,
  fetched_at     timestamptz NOT NULL DEFAULT now(),

  raw            jsonb NULL,
  status         news.article_status NOT NULL DEFAULT 'NEW',

  CONSTRAINT articles_title_not_blank CHECK (length(btrim(title)) > 0),
  CONSTRAINT articles_url_not_blank CHECK (length(btrim(url)) > 0),
  CONSTRAINT articles_canonical_url_not_blank CHECK (length(btrim(canonical_url)) > 0),

  CONSTRAINT uq_articles_canonical_url UNIQUE (canonical_url)
);

-- Indexes (make searches faster)
CREATE INDEX IF NOT EXISTS ix_articles_published_at_desc
  ON news.articles (published_at DESC);

CREATE INDEX IF NOT EXISTS ix_articles_source_published_at_desc
  ON news.articles (source_id, published_at DESC);

CREATE INDEX IF NOT EXISTS ix_articles_status
  ON news.articles (status);
