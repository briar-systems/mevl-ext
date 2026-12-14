-- the schema of the sync tool
/* a block comment
   over two lines */
CREATE TABLE IF NOT EXISTS users (
    id          BIGSERIAL PRIMARY KEY,
    email       VARCHAR(255) NOT NULL UNIQUE,
    name        text DEFAULT 'it''s unnamed',
    balance     NUMERIC(10, 2) DEFAULT 0.00,
    active      boolean NOT NULL DEFAULT TRUE,
    created_at  TIMESTAMP WITH TIME ZONE DEFAULT now()
);

create table "order" (
    id       integer primary key autoincrement,
    user_id  bigint references users(id) on delete cascade,
    "select" jsonb,
    `from`   double precision,
    total    decimal(12, 2) check (total >= 0)
);

CREATE UNIQUE INDEX idx_users_email ON users (lower(email));

Select u.name, Count(o.id) As orders, coalesce(SUM(o.total), 0) AS spent
FROM users u
LEFT JOIN "order" o ON o.user_id = u.id -- a note after code
WHERE u.active IS NOT FALSE
  AND u.email LIKE '%@example.com'
  AND o.total BETWEEN 1.5e2 AND 9999
  AND u.name <> 'a -- that is no comment'
GROUP BY u.name
HAVING count(o.id) > 3
ORDER BY spent DESC NULLS LAST
LIMIT 10 OFFSET 20;

INSERT INTO users (email, name) VALUES ('a@example.com', NULL)
ON CONFLICT (email) DO UPDATE SET name = excluded.name
RETURNING id, created_at::date;

WITH RECURSIVE tree(id, depth) AS (
    SELECT id, 0 FROM nodes WHERE parent IS NULL
    UNION ALL
    SELECT n.id, t.depth + 1 FROM nodes n JOIN tree t ON n.parent = t.id
)
SELECT * FROM tree WHERE depth < $1;

SELECT e.type, e.key, o.user, t.date, s.index AS "a ""quoted"" name"
FROM events e JOIN orders o ON o.event = e.id
WHERE e.note = 'it''s a text
  over two lines, and it''s one text' AND o.count > 0;

SELECT E'it\'s escaped', name FROM users WHERE name LIKE '10\%' ESCAPE '\';

PRAGMA foreign_keys = ON;
BEGIN; UPDATE users SET balance = balance - 10 WHERE id = 7; COMMIT;
SELECT 'a text left open
over a line', updated_at FROM users;
