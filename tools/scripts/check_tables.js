const { Client } = require('./server/node_modules/pg');
const connStr = (process.env.DATABASE_URL || (() => { throw new Error('DATABASE_URL is not set'); })());

async function main() {
  const client = new Client({ connectionString: connStr, ssl: { rejectUnauthorized: false } });
  await client.connect();
  const res = await client.query("SELECT table_name FROM information_schema.tables WHERE table_schema = 'public' ORDER BY table_name");
  console.log('Existing public tables:');
  console.log(res.rows.map(r => r.table_name));
  await client.end();
}

main().catch(console.error);
