// Node.js 22+; npm install @creekx/sdk@0.1.0. Requires sdk-common.mjs beside this file.
import { serverOrigin, flags, makeClient, httpFailure, main, safeError } from './sdk-common.mjs';

export async function provision(env, args = [], factory) {
  const options = flags(args, ['--apply']);
  const server = serverOrigin(env.CREEKX_SERVER);
  const name = env.CREEKX_STREAM_NAME?.trim();
  const key = env.CREEKX_IDEMPOTENCY_KEY;
  if (!name || name.length > 160)
    throw safeError('Set CREEKX_STREAM_NAME to a non-empty name of at most 160 characters.');
  if (!/^[A-Za-z0-9._-]{1,128}$/.test(key ?? ''))
    throw safeError(
      'Set a stable CREEKX_IDEMPOTENCY_KEY (1–128 letters, digits, dots, underscores or hyphens). Reuse it only for this operation.',
    );
  if (!options.has('--apply'))
    return {
      dryRun: true,
      server,
      name,
      operation: 'POST /v1/streams',
      message:
        'No request sent. Add --apply to create or recover this operation using the same idempotency key.',
    };
  const client = await makeClient({ server, apiKey: env.CREEKX_API_KEY }, factory);
  let result;
  try {
    result = await client.api.POST('/streams', {
      params: { header: { 'idempotency-key': key } },
      body: { name },
    });
  } catch {
    throw safeError(
      'Create was not confirmed. Keep this exact name and idempotency key. Retry only within the server retention window, or reconcile Streams first.',
    );
  }
  if (!result.response.ok || !result.data?.id)
    throw httpFailure(result.response.status, 'Provisioning');
  return {
    dryRun: false,
    id: result.data.id,
    name: result.data.name,
    message: 'No publisher key was revealed and no public watch link was created.',
  };
}

main(
  import.meta.url,
  provision,
  'Usage: node --env-file=.env sdk-provision-stream.mjs [--apply]\nDefault: validate only. --apply uses CREEKX_SERVER, CREEKX_API_KEY, CREEKX_STREAM_NAME and a stable CREEKX_IDEMPOTENCY_KEY.',
);
