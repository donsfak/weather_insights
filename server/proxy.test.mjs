import { test } from 'node:test';
import assert from 'node:assert/strict';
import { once } from 'node:events';
import { weatherServer } from './proxy.mjs';

const key='fixture-only';
const origin='https://weather.example';
async function setup(t, extra={}) {
  const calls=[];
  const server=weatherServer({key,origin,request:async(url,options)=>{
    calls.push(url);
    assert.equal(options.redirect,'error');
    return url.hostname.startsWith('tile.')
      ? new Response('png',{headers:{'content-type':'image/png'}})
      : Response.json({ok:true});
  },...extra});
  server.listen(0,'127.0.0.1');
  await once(server,'listening');
  t.after(()=>server.close());
  return {calls,get:(path,options)=>fetch('http://127.0.0.1:'+server.address().port+path,options)};
}
test('requires server configuration',()=>{
  assert.throws(()=>weatherServer({}));
  assert.throws(()=>weatherServer({key,budget:0}));
});
test('forwards only the configured services and adds credentials internally',async t=>{
  const {get,calls}=await setup(t);
  for(const route of ['forecast?q=Saint-%C3%89tienne','forecast?lat=0&lon=-4.1','air?lat=48&lon=2','locations?q=Paris','tiles/4/1/2.png','current?lat=5&lon=-4']){
    const response=await get('/v1/'+route,{headers:{origin}});
    assert.equal(response.status,200);
    assert.equal(response.headers.get('access-control-allow-origin'),origin);
    assert.equal((await response.text()).includes(key),false);
  }
  assert.deepEqual(calls.map(u=>u.pathname),['/data/2.5/forecast','/data/2.5/forecast','/data/2.5/air_pollution','/geo/1.0/direct','/map/temp_new/4/1/2.png','/data/2.5/weather']);
  assert.equal(calls[0].searchParams.get('q'),'Saint-Étienne');
  assert.equal(calls[5].searchParams.get('units'),'metric');
  assert.equal(calls[0].searchParams.get('units'),'metric');
  assert.equal(calls[3].searchParams.get('limit'),'5');
  for(const url of calls)assert.equal(url.searchParams.get('appid'),key);
});
test('invalid input does not use quota',async t=>{
  const {get,calls}=await setup(t,{budget:1});
  for(const route of ['current?q=Paris','forecast?q=','air?lat=91&lon=0','forecast?q=A&q=B','tiles/3/8/0.png','locations?q=a&limit=1']){
    assert.equal((await get('/v1/'+route)).status,400);
  }
  assert.equal((await get('/v1/forecast?q=Paris',{headers:{origin:'https://other.example'}})).status,403);
  assert.equal((await get('/v1/forecast?q=Paris',{method:'POST'})).status,405);
  assert.equal(calls.length,0);
  assert.equal((await get('/v1/forecast?q=Paris')).status,200);
  assert.equal((await get('/v1/forecast?q=Paris')).status,429);
  assert.equal((await get('/healthz')).status,200);
});
test('errors never include upstream diagnostics',async t=>{
  for(const request of [async()=>{throw Error(key)},async()=>new Response(key,{status:401}),async()=>Response.json({error:key})]){
    const {get}=await setup(t,{request});
    const r=await get('/v1/forecast?q=Paris');
    assert.equal(r.status,502);
    assert.equal((await r.text()).includes(key),false);
  }
});

test('upstream failures return only stable error categories',async t=>{
  for(const [status,code] of [[401,'PROVIDER_AUTH'],[403,'PROVIDER_DENIED'],[500,'PROVIDER_ERROR'],[null,'PROVIDER_CONNECTION']]){
    const {get}=await setup(t,{request:async()=>{
      if (!status) throw Error(key);
      return new Response(key,{status});
    }});
    const result=await get('/v1/current?lat=5.35&lon=-4');
    assert.equal(result.status,502);
    assert.deepEqual(await result.json(),{message:'Weather unavailable',code});
  }
});
