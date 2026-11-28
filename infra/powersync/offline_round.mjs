import pg from 'pg';
import {
  column,
  createConsoleLogger,
  LogLevels,
  PowerSyncDatabase,
  Schema,
  SyncStreamConnectionMethod,
  Table,
} from '@powersync/node';

const noteId = process.env.NOTE_ID;
const noteBody = process.env.NOTE_BODY;
const noteChannel = process.env.NOTE_CHANNEL;
const endpoint = process.env.POWERSYNC_URL;

const schema = new Schema({
  maker_messages: new Table({
    channel_name: column.text,
    body: column.text,
  }),
});

const logger = createConsoleLogger({
  prefix: 'powersync-proof',
  minLevel: LogLevels.error,
});

function safeMessage(err) {
  const text = String(err && err.message ? err.message : err);
  if (text.includes('eyJ') || text.includes('postgresql://') || text.includes('postgres://')) {
    return 'sync step failed without printing credentials';
  }
  return text;
}

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

async function waitForSecondClientSync(db) {
  const controller = new AbortController();
  let timedOut = false;
  const timer = setTimeout(() => {
    timedOut = true;
    controller.abort();
  }, 90000);
  try {
    await db.waitForFirstSync(controller.signal);
  } finally {
    clearTimeout(timer);
  }
  if (timedOut) {
    throw new Error('second client first sync timed out');
  }
}

async function openClient(filename) {
  const db = new PowerSyncDatabase({
    schema,
    database: { dbFilename: filename },
    logger,
  });
  if (typeof db.init === 'function') {
    await db.init();
  }
  return db;
}

function authenticator() {
  return {
    async resolveCredentials() {
      const token = process.env.POWERSYNC_TOKEN;
      if (!token) {
        throw new Error('demo token is missing');
      }
      return token;
    },
  };
}

function uploadToPostgres(client) {
  return async ({ database }) => {
    const batch = await database.getCrudBatch();
    if (!batch) {
      return;
    }
    for (const op of batch.crud) {
      if (op.table !== 'maker_messages') {
        throw new Error(`unexpected table ${op.table}`);
      }
      const kind = String(op.op ?? op.type ?? '').toUpperCase();
      if (kind === 'DELETE') {
        await client.query('DELETE FROM maker_messages WHERE id = $1', [op.id]);
        continue;
      }
      if (kind !== 'PUT' && kind !== 'PATCH' && kind !== 'INSERT') {
        throw new Error(`unexpected crud op ${kind}`);
      }
      const data = op.opData ?? {};
      const channel = data.channel_name;
      const body = data.body;
      if (!channel || !body) {
        throw new Error(`crud op ${kind} is missing channel_name or body`);
      }
      await client.query(
        `INSERT INTO maker_messages (id, channel_name, body)
         VALUES ($1, $2, $3)
         ON CONFLICT (id) DO UPDATE
         SET channel_name = EXCLUDED.channel_name, body = EXCLUDED.body`,
        [op.id, channel, body],
      );
    }
    await batch.complete();
  };
}

async function connect(db, client, upload) {
  await db.connect({
    powerSyncEndpoint: endpoint,
    authenticator: authenticator(),
    upload: upload ?? (async () => {}),
    connectionMethod: SyncStreamConnectionMethod.WEB_SOCKET,
  });
  if (client) {
    return;
  }
}

async function main() {
  if (!noteId || !noteBody || !noteChannel || !endpoint) {
    throw new Error('NOTE_ID, NOTE_BODY, NOTE_CHANNEL, and POWERSYNC_URL are required');
  }

  const client = new pg.Client({
    host: process.env.PGHOST,
    port: Number(process.env.PGPORT || 5432),
    user: process.env.PGUSER,
    password: process.env.PGPASSWORD,
    database: process.env.PGDATABASE,
  });
  await client.connect();

  const dbA = await openClient('/work/client-a.sqlite');
  const dbB = await openClient('/work/client-b.sqlite');
  try {
    await dbA.execute(
      'INSERT INTO maker_messages (id, channel_name, body) VALUES (?, ?, ?)',
      [noteId, noteChannel, noteBody],
    );
    const local = await dbA.get(
      'SELECT id, channel_name, body FROM maker_messages WHERE id = ?',
      [noteId],
    );
    if (!local || local.body !== noteBody || local.channel_name !== noteChannel) {
      throw new Error('offline write did not land in the first local database');
    }

    const before = await client.query('SELECT id FROM maker_messages WHERE id = $1', [noteId]);
    if (before.rowCount) {
      throw new Error('row was in Postgres before the offline client uploaded');
    }

    await connect(dbA, client, uploadToPostgres(client));

    let uploaded = false;
    for (let i = 0; i < 90; i += 1) {
      const found = await client.query(
        'SELECT channel_name, body FROM maker_messages WHERE id = $1',
        [noteId],
      );
      if (found.rowCount === 1 && found.rows[0].body === noteBody) {
        uploaded = true;
        break;
      }
      await sleep(1000);
    }
    if (!uploaded) {
      throw new Error('offline write did not upload into the demo database');
    }

    await connect(dbB, null, async () => {});
    await waitForSecondClientSync(dbB);

    let synced = null;
    for (let i = 0; i < 90; i += 1) {
      synced = await dbB.getOptional(
        'SELECT id, channel_name, body FROM maker_messages WHERE id = ?',
        [noteId],
      );
      if (synced && synced.body === noteBody && synced.channel_name === noteChannel) {
        break;
      }
      synced = null;
      await sleep(1000);
    }
    if (!synced) {
      throw new Error('second client did not read the uploaded message');
    }

    console.log(`powersync round ok ${noteId}`);
  } finally {
    await dbA.disconnect().catch(() => {});
    await dbA.close().catch(() => {});
    await dbB.disconnect().catch(() => {});
    await dbB.close().catch(() => {});
    await client.end().catch(() => {});
  }
}

main()
  .then(() => process.exit(0))
  .catch((err) => {
    console.error(safeMessage(err));
    process.exit(1);
  });
