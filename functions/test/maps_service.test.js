'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { criarMapsService } = require('../maps_service');
const centro = { latitude: -5, longitude: -42 };
const busca = { texto: 'academia', centro };
const rota = { origem: centro, destino: { latitude: -6, longitude: -42 }, modo: 'WALK' };
const chave = 'chave-ficticia-teste';
const resposta = (dados) => ({ ok: true, json: async () => dados });
const servico = (dados) => criarMapsService({ chave, fetchImpl: async () => resposta(dados) });

test('simulacao nunca invoca fetch e sinaliza dados ficticios', async () => {
  let chamadas = 0;
  const s = criarMapsService({ simulado: true, fetchImpl: async () => { chamadas++; } });
  assert.equal((await s.buscarLocais(busca)).simulado, true);
  const r = await s.calcularRota(rota);
  assert.equal(r.simulado, true);
  assert.equal(r.duracao, 900);
  assert.ok(r.polyline.length > 0);
  assert.equal(chamadas, 0);
});
test('Places usa campos restritos e retorna somente dados necessarios', async () => {
  let chamada;
  const s = criarMapsService({ chave, fetchImpl: async (url, opcoes) => {
    chamada = { url, opcoes };
    return resposta({ places: [{ id: 'p1', displayName: { text: 'Academia' },
      formattedAddress: 'Rua ficticia', location: centro, extra: chave },
      { id: 'invalido', location: { latitude: 100, longitude: 0 } }] });
  } });
  const r = await s.buscarLocais(busca);
  assert.equal(chamada.url, 'https://places.googleapis.com/v1/places:searchText');
  assert.equal(chamada.opcoes.headers['X-Goog-Api-Key'], chave);
  assert.equal(chamada.opcoes.headers['X-Goog-FieldMask'], 'places.id,places.displayName,places.formattedAddress,places.location');
  assert.equal(JSON.parse(chamada.opcoes.body).textQuery, 'academia');
  assert.ok(chamada.opcoes.signal instanceof AbortSignal);
  assert.deepEqual(r, { simulado: false, locais: [{ id: 'p1', nome: 'Academia', endereco: 'Rua ficticia', lat: -5, lng: -42 }] });
});
test('Routes converte duracao e usa modalidade solicitada', async () => {
  let chamada;
  const s = criarMapsService({ chave, fetchImpl: async (url, opcoes) => {
    chamada = { url, opcoes };
    return resposta({ routes: [{ distanceMeters: 1200, duration: '60.1s', polyline: { encodedPolyline: '????' } }] });
  } });
  assert.deepEqual(await s.calcularRota(rota), { distancia: 1200, duracao: 61, polyline: '????', simulado: false });
  assert.equal(chamada.url, 'https://routes.googleapis.com/directions/v2:computeRoutes');
  assert.equal(JSON.parse(chamada.opcoes.body).travelMode, 'WALK');
  assert.equal(chamada.opcoes.headers['X-Goog-FieldMask'], 'routes.distanceMeters,routes.duration,routes.polyline.encodedPolyline');
});
test('trata resultados vazios e respostas malformadas', async () => {
  assert.deepEqual(await servico({}).buscarLocais(busca), { locais: [], simulado: false });
  await assert.rejects(servico({}).calcularRota(rota), { codigo: 'not-found' });
  await assert.rejects(servico({ places: {} }).buscarLocais(busca), { codigo: 'unavailable' });
  await assert.rejects(servico({ routes: [{ duration: 'erro' }] }).calcularRota(rota), { codigo: 'unavailable' });
});
test('sem chave falha antes de chamar rede', async () => {
  let chamadas = 0;
  const s = criarMapsService({ fetchImpl: async () => { chamadas++; } });
  await assert.rejects(s.buscarLocais(busca), { codigo: 'failed-precondition' });
  assert.equal(chamadas, 0);
});
test('falhas externas e abortos nao vazam detalhes', async () => {
  for (const status of [403, 429, 500]) {
    const s = criarMapsService({ chave, fetchImpl: async () => ({ ok: false, status }) });
    await assert.rejects(s.buscarLocais(busca), { codigo: status === 429 ? 'resource-exhausted' : 'unavailable' });
  }
  const s = criarMapsService({ chave, fetchImpl: async () => { throw new DOMException(chave, 'TimeoutError'); } });
  await assert.rejects(s.calcularRota(rota), (e) => e.codigo === 'unavailable' && !e.message.includes(chave));
});
