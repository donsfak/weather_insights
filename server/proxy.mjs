import { createServer } from 'node:http';

const api = 'https://api.openweathermap.org';
const tile = /^\/v1\/tiles\/(\d{1,2})\/(\d{1,7})\/(\d{1,7})\.png$/;
const decimal = /^-?\d{1,3}(?:\.\d{1,18})?$/;

function destination(pathname, params) {
  const match = tile.exec(pathname);
  if (match && params.size === 0) {
    const [z,x,y] = match.slice(1).map(Number);
    if (z > 20 || x >= 2 ** z || y >= 2 ** z) return;
    return new URL(`https://tile.openweathermap.org/map/temp_new/${z}/${x}/${y}.png`);
  }
  const forecast = pathname === '/v1/forecast';
  const current = pathname === '/v1/current';
  const locations = pathname === '/v1/locations';
  if (!forecast && !current && !locations && pathname !== '/v1/air') return;
  const url = new URL(locations ? '/geo/1.0/direct' :
    forecast ? '/data/2.5/forecast' : current ? '/data/2.5/weather' : '/data/2.5/air_pollution', api);
  const city = params.get('q')?.trim();
  if ((locations || forecast) && params.size === 1 && city &&
      city.length <= 120 && !/[\x00-\x1f\x7f]/u.test(city)) {
    url.searchParams.set('q', city);
  } else if (!locations && params.size === 2) {
    for (const [name, limit] of [['lat',90],['lon',180]]) {
      const value = params.get(name);
      if (!decimal.test(value) || Math.abs(Number(value)) > limit) return;
      url.searchParams.set(name, value);
    }
  } else return;
  if (forecast || current) url.searchParams.set('units','metric');
  if (locations) url.searchParams.set('limit','5');
  return url;
}

export function weatherServer({key, origin, budget = 55, request = fetch}) {
  if (!key?.trim() || key === 'your_api_key_here') throw new Error('OPENWEATHER_API_KEY required');
  if (!Number.isSafeInteger(budget) || budget < 1) throw new Error('Invalid request budget');
  if (origin && new URL(origin).origin !== origin) throw new Error('Invalid WEB_ORIGIN');
  // Shared per-process budget, including map tiles. Do not retain IPs or GPS data.
  const timestamps = [];
  return createServer({maxHeaderSize:8192, requestTimeout:10000}, async (req,res) => {
    res.setHeader('X-Content-Type-Options','nosniff');
    res.setHeader('Cache-Control','no-store');
    const reply = (status, message, code) => {
      res.writeHead(status, {'Content-Type':'application/json'});
      res.end(JSON.stringify({message, code}));
    };
    if (req.method !== 'GET') return reply(405,'GET only');
    if (req.headers.origin) {
      if (req.headers.origin !== origin) return reply(403,'Origin not allowed');
      res.setHeader('Access-Control-Allow-Origin',origin);
      res.setHeader('Vary','Origin');
    }
    if (req.url === '/healthz') return reply(200,'ready');
    if (!req.url.startsWith('/v1/')) return reply(404,'Not found');
    const {pathname,searchParams} = new URL(req.url,'http://localhost');
    const upstream = destination(pathname,searchParams);
    if (!upstream) return reply(400,'Invalid weather request');
    const now = Date.now();
    while (timestamps.length && now - timestamps[0] >= 60000) timestamps.shift();
    if (timestamps.length >= budget) {
      res.setHeader('Retry-After','60');
      return reply(429,'Weather temporarily limited');
    }
    timestamps.push(now);
    upstream.searchParams.set('appid',key);
    const png = tile.test(pathname);
    try {
      const result = await request(upstream,{redirect:'error',signal:AbortSignal.timeout(8000)});
      if (result.status !== 200) {
        await result.body?.cancel();
        const status = [404,429].includes(result.status) ? result.status : 502;
        // Only expose a fixed category, never the provider's response or URL.
        const code = result.status === 401 ? 'PROVIDER_AUTH' :
          result.status === 403 ? 'PROVIDER_DENIED' :
          status === 502 ? 'PROVIDER_ERROR' : undefined;
        return reply(status,'Weather unavailable',code);
      }
      const mime = png ? 'image/png' : 'application/json';
      if (result.headers.get('content-type')?.split(';')[0] !== mime) {
        await result.body?.cancel();
        return reply(502,'Invalid response');
      }
      const body = Buffer.from(await result.arrayBuffer());
      if (!png && body.includes(key)) return reply(502,'Invalid response');
      if (png) res.setHeader('Cache-Control','private, max-age=600');
      res.writeHead(200,{'Content-Type':mime});
      res.end(body);
    } catch {
      reply(502,'Weather unavailable','PROVIDER_CONNECTION');
    }
  });
}
