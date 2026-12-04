// The command the Docker image runs: `node openote-server.mjs`.
import { main } from './main.js';

main().catch((e: unknown) => {
  process.stderr.write(`The server could not start: ${e instanceof Error ? e.message : String(e)}\n`);
  process.exit(1);
});
