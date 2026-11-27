// Node.js 22+; npm install @creekx/sdk@0.1.0. Requires sdk-common.mjs beside this file.
import {
  serverOrigin,
  flags,
  streamId,
  makeClient,
  httpFailure,
  main,
  safeError,
} from './sdk-common.mjs';

export async function privatePlayback(env, args = [], factory) {
  const options = flags(args, ['--issue', '--show-link', '--one-viewer']);
  if (options.has('--show-link') && !options.has('--issue'))
    throw safeError('--show-link requires --issue. The resulting URL is a secret.');
  const server = serverOrigin(env.CREEKX_SERVER);
  const id = streamId(env.CREEKX_STREAM_ID);
  const seconds = Number(env.CREEKX_TOKEN_SECONDS ?? 300);
  if (!Number.isInteger(seconds) || seconds < 60 || seconds > 900)
    throw safeError('Use CREEKX_TOKEN_SECONDS between 60 and 900 for this short-lived example.');
  const oneTime = options.has('--one-viewer');
  if (!options.has('--issue'))
    return {
      dryRun: true,
      server,
      streamId: id,
      use: 'play',
      expiresInSeconds: seconds,
      oneTime,
      message: 'No token created. Add --issue to mint one.',
    };
  const client = await makeClient({ server, apiKey: env.CREEKX_API_KEY }, factory);
  let result;
  try {
    result = await client.streams.createToken(id, {
      use: 'play',
      expiresInSeconds: seconds,
      oneTime,
    });
  } catch (error) {
    throw httpFailure(error.status, 'Token issuance');
  }
  const answer = {
    dryRun: false,
    streamId: id,
    expiresAt: result.expiresAt,
    oneTime: result.oneTime,
    linkHidden: true,
  };
  if (options.has('--show-link')) {
    const path = result.watch?.watchPath;
    if (typeof path !== 'string' || !path.startsWith(`/watch/${id}/`))
      throw safeError('Unexpected watch path. Inspect the response privately.');
    return { ...answer, linkHidden: false, watchUrl: server + path };
  }
  return answer;
}

main(
  import.meta.url,
  privatePlayback,
  'Usage: node --env-file=.env sdk-private-playback.mjs [--issue] [--show-link] [--one-viewer]\nDefault: validate only. Set CREEKX_SERVER and CREEKX_STREAM_ID; issuance also needs CREEKX_API_KEY. --show-link reveals a secret.',
);
