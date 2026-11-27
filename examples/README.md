# Examples

Small Node.js 22+ programs that use the [`@creekx/sdk`](https://www.npmjs.com/package/@creekx/sdk)
package against your own creekX server.

```bash
npm install @creekx/sdk
cp .env.example .env    # then fill in your server and an API key from Developers in the console
```

| File | What it does |
|---|---|
| `sdk-provision-stream.mjs` | Creates a stream, safely retried with an idempotency key. Dry run unless `--apply` |
| `sdk-private-playback.mjs` | Issues a short-lived play token for a private viewer |
| `sdk-webhook-receiver.mjs` | Receives and verifies signed webhooks from creekX |
| `sdk-common.mjs` | Shared helpers used by the others |

```bash
node --env-file=.env sdk-provision-stream.mjs            # check only, sends nothing
node --env-file=.env sdk-provision-stream.mjs --apply    # creates the stream
```

Keep API keys, stream keys and webhook secrets on your server. Never put them in a web page or a
commit.
