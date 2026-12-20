import { readFileSync } from 'node:fs';
import { weatherServer } from './proxy.mjs';

const env = process.env;
const server = weatherServer({
  key: env.OPENWEATHER_KEY_FILE
    ? readFileSync(env.OPENWEATHER_KEY_FILE,'utf8').trim()
    : env.OPENWEATHER_API_KEY?.trim(),
  origin: env.WEB_ORIGIN,
  budget: Number(env.REQUESTS_PER_MINUTE ?? 55)
});
server.listen(Number(env.PORT ?? 8080), env.HOST ?? '127.0.0.1');
for (const signal of ['SIGTERM','SIGINT']) process.on(signal,()=>server.close());
