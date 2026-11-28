import { readdir, readFile } from 'node:fs/promises';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { config } from 'dotenv';
import { Pool } from 'pg';

config({ path: fileURLToPath(new URL('../../../.env', import.meta.url)) });
const databaseUrl = process.env.DATABASE_URL;
if (!databaseUrl) throw new Error('DATABASE_URL must be set');

const pool = new Pool({ connectionString: databaseUrl });
const directory = fileURLToPath(new URL('.', import.meta.url));

async function run(): Promise<void> {
  const isSeed = process.argv[2] === 'seed';
  const folder = join(directory, isSeed ? 'seeds' : 'migrations');
  const files = (await readdir(folder))
    .filter((name) => name.endsWith('.sql'))
    .sort();

  if (!isSeed) {
    await pool.query(
      `CREATE TABLE IF NOT EXISTS schema_migrations (
         name text PRIMARY KEY,
         applied_at timestamptz NOT NULL DEFAULT now()
       )`,
    );
  }

  for (const name of files) {
    if (!isSeed) {
      const applied = await pool.query(
        'SELECT 1 FROM schema_migrations WHERE name = $1',
        [name],
      );
      if (applied.rowCount) continue;
    }

    const sql = await readFile(join(folder, name), 'utf8');
    const client = await pool.connect();
    try {
      await client.query('BEGIN');
      await client.query(sql);
      if (!isSeed) {
        await client.query('INSERT INTO schema_migrations (name) VALUES ($1)', [
          name,
        ]);
      }
      await client.query('COMMIT');
      console.log(`${isSeed ? 'Seeded' : 'Applied'} ${name}`);
    } catch (error) {
      await client.query('ROLLBACK');
      throw error;
    } finally {
      client.release();
    }
  }
}

try {
  await run();
} finally {
  await pool.end();
}
