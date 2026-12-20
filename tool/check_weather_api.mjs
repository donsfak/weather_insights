import { strict as assert } from 'node:assert';

const base = new URL(process.argv[2] ?? process.env.WEATHER_API_URL);
assert.ok(base.protocol === 'https:' ||
  (base.protocol === 'http:' && ['localhost','127.0.0.1'].includes(base.hostname)),
  'HTTPS required outside localhost');
assert.ok(!base.username && !base.password && base.href === base.origin + '/',
  'Expected a public origin without a path or credentials');

async function check(path, valid) {
  const response = await fetch(new URL(path, base), {
    redirect: 'error', signal: AbortSignal.timeout(12000)
  });
  const route = path.split('?')[0];
  assert.equal(response.status, 200, route + ' HTTP ' + response.status);
  assert.ok(valid(await response.json()), route + ' unexpected response');
  console.log(route + ' OK');
}

await check('/healthz', body => body.message === 'ready');
const coords = '?lat=5.35&lon=-4';
await check('/v1/current' + coords, body =>
  Number.isFinite(body.main?.temp) && Number.isInteger(body.dt) && !!body.weather?.[0]?.icon);
await check('/v1/forecast' + coords, body =>
  Array.isArray(body.list) && Number.isFinite(body.list[0]?.main?.temp));
