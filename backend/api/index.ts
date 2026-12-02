import type { IncomingMessage, ServerResponse } from 'node:http';
import { buildApp } from '../src/app.js';

// Vercel invokes this function for every request. The application itself stays
// transport-agnostic; the standalone listener remains in src/server.ts for
// local development and Docker.
const appPromise = buildApp();

export default async function handler(
  request: IncomingMessage,
  response: ServerResponse,
): Promise<void> {
  const app = await appPromise;
  await app.ready();
  app.server.emit('request', request, response);
}
