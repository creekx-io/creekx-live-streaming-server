import process from 'node:process';
import { resolve } from 'node:path';
import { fileURLToPath, URL } from 'node:url';

export function serverOrigin(value) {
  let url;
  try {
    url = new URL(value);
  } catch {
    throw safeError('Set CREEKX_SERVER to your trusted HTTPS origin.');
  }
  const loopback = ['localhost', '127.0.0.1', '[::1]'].includes(url.hostname);
  if (
    (url.protocol !== 'https:' && !(loopback && url.protocol === 'http:')) ||
    url.username ||
    url.password ||
    url.search ||
    url.hash ||
    url.pathname !== '/'
  ) {
    throw safeError(
      'Use an HTTPS origin without credentials, path, query or fragment. HTTP is allowed only on loopback.',
    );
  }
  return url.origin;
}

export function flags(args, allowed) {
  if (args.some((arg) => !allowed.includes(arg)))
    throw safeError('Unknown option. Read the example command before running it.');
  return new Set(args);
}

export function streamId(value) {
  if (!/^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$/i.test(value ?? ''))
    throw safeError('Set CREEKX_STREAM_ID to a stream UUID.');
  return value;
}

export async function makeClient({ server, apiKey }, factory) {
  if (typeof apiKey !== 'string' || !apiKey.trim())
    throw safeError('Set CREEKX_API_KEY privately on this backend.');
  const options = {
    server,
    apiKey,
    maxRetries: 0,
    fetch: (input, init) =>
      globalThis.fetch(input, {
        ...init,
        redirect: 'error',
        signal: globalThis.AbortSignal.timeout(10000),
      }),
  };
  if (factory) return factory(options);
  const { CreekX } = await import('@creekx/sdk');
  return new CreekX(options);
}

export function httpFailure(status, action) {
  return safeError(
    `${action} was not confirmed${Number.isInteger(status) ? ` (HTTP ${status})` : ''}. Check access, configuration and the server privately; response bodies and credentials are not printed.`,
  );
}

export function main(meta, run, usage) {
  if (!process.argv[1] || resolve(process.argv[1]) !== fileURLToPath(meta)) return;
  if (process.argv.slice(2).length === 1 && process.argv[2] === '--help') {
    process.stdout.write(usage + '\n');
    return;
  }
  run(process.env, process.argv.slice(2))
    .then((result) => {
      if (result !== undefined) process.stdout.write(JSON.stringify(result, null, 2) + '\n');
    })
    .catch((error) => {
      // SDK exceptions may include a server response. Only our explicitly marked errors are printed.
      process.stderr.write(
        (error.exampleSafe
          ? error.message
          : 'The operation failed. Review configuration and server logs privately; no credentials or response body were printed.') +
          '\n',
      );
      process.exitCode = 1;
    });
}

export function safeError(message) {
  const error = new Error(message);
  error.exampleSafe = true;
  return error;
}
