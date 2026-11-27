// Local development receiver. Put a trusted HTTPS reverse proxy in front of it for a remote server.
import { createServer } from 'node:http';
import { Buffer } from 'node:buffer';
import process from 'node:process';
import { main, safeError } from './sdk-common.mjs';

export function webhookReceiver({ secret, verify, onEvent, now = Date.now, capacity = 1000 }) {
  if (typeof secret !== 'string' || secret.length < 32)
    throw safeError(
      'Set the webhook signing secret privately (at least 32 characters). This is not the API key.',
    );
  const seen = new Map();
  const check = verify ?? (async (options) => (await import('@creekx/sdk')).verifyWebhook(options));
  const server = createServer({ maxHeaderSize: 16384 }, async (req, res) => {
    res.setHeader('Content-Type', 'application/json');
    res.setHeader('Cache-Control', 'no-store');
    const answer = (status, value) => {
      res.writeHead(status);
      res.end(JSON.stringify(value));
    };
    if (req.url !== '/webhooks/creekx') {
      req.resume();
      return answer(404, { error: 'Not found' });
    }
    if (req.method !== 'POST') {
      req.resume();
      res.setHeader('Allow', 'POST');
      return answer(405, { error: 'Use POST' });
    }
    if ((req.headers['content-type'] ?? '').split(';')[0].trim() !== 'application/json') {
      req.resume();
      return answer(415, { error: 'Use application/json' });
    }
    let rawBody;
    try {
      rawBody = await new Promise((resolve, reject) => {
        const chunks = [];
        let bytes = 0;
        let finished = false;
        req.on('data', (chunk) => {
          if (finished) return;
          bytes += chunk.length;
          if (bytes > 65536) {
            finished = true;
            reject({ status: 413 });
            return;
          }
          chunks.push(chunk);
        });
        req.once('end', () => {
          if (!finished) {
            finished = true;
            resolve(Buffer.concat(chunks).toString('utf8'));
          }
        });
        req.once('error', () => reject({ status: 400 }));
        req.once('aborted', () => reject({ status: 400 }));
      });
    } catch (error) {
      req.resume();
      if (!res.headersSent)
        answer(error.status, {
          error: error.status === 413 ? 'Body too large' : 'Incomplete body',
        });
      return;
    }
    const signature = req.headers['creekx-signature'];
    let event;
    try {
      event = await check({
        rawBody,
        signature: typeof signature === 'string' ? signature : undefined,
        secret,
        nowMs: now(),
      });
    } catch {
      return answer(401, { error: 'Signature or event invalid' });
    }
    if (
      !event ||
      typeof event !== 'object' ||
      typeof event.id !== 'string' ||
      !event.id ||
      event.id.length > 128 ||
      typeof event.type !== 'string' ||
      event.type.length > 128
    )
      return answer(400, { error: 'Invalid event shape' });
    const current = now();
    for (const [id, record] of seen) if (record.until < current) seen.delete(id);
    const previous = seen.get(event.id);
    if (previous?.done) return answer(200, { received: true, duplicate: true });
    if (previous || seen.size >= capacity) {
      res.setHeader('Retry-After', '1');
      return answer(503, { error: 'Retry later' });
    }
    const timestamp = Number(/(?:^|,)\s*t=(\d+)/.exec(signature ?? '')?.[1]);
    const record = {
      done: false,
      until: Number.isFinite(timestamp) ? timestamp * 1000 + 300000 : current + 600000,
    };
    seen.set(event.id, record);
    try {
      await onEvent(event);
      record.done = true;
      return answer(200, { received: true, duplicate: false });
    } catch {
      seen.delete(event.id);
      return answer(500, { error: 'Event was not processed; retry is allowed' });
    }
  });
  server.headersTimeout = 10000;
  server.requestTimeout = 15000;
  server.keepAliveTimeout = 5000;
  return server;
}

main(
  import.meta.url,
  async (env, args) => {
    if (args.length) throw safeError('This receiver accepts no command-line arguments.');
    const port = Number(env.CREEKX_WEBHOOK_PORT ?? 4700);
    if (!Number.isInteger(port) || port < 1024 || port > 65535)
      throw safeError('Use CREEKX_WEBHOOK_PORT between 1024 and 65535.');
    const { verifyWebhook } = await import('@creekx/sdk');
    const server = webhookReceiver({
      secret: env.CREEKX_WEBHOOK_SECRET,
      verify: verifyWebhook,
      onEvent: async (event) => {
        // Replace with a durable queue or transaction; do not log event.data or secrets.
        process.stdout.write(JSON.stringify({ eventId: event.id, type: event.type }) + '\n');
      },
    });
    await new Promise((resolve, reject) => {
      server.once('error', reject);
      server.listen(port, '127.0.0.1', resolve);
    });
    process.stdout.write(`Local receiver: http://127.0.0.1:${port}/webhooks/creekx\n`);
    const stop = () => {
      server.close();
      server.closeAllConnections();
    };
    process.once('SIGINT', stop);
    process.once('SIGTERM', stop);
  },
  'Usage: node --env-file=.env sdk-webhook-receiver.mjs\nSet CREEKX_WEBHOOK_SECRET and optionally CREEKX_WEBHOOK_PORT. Binds to loopback only; signature verification requires @creekx/sdk.',
);
