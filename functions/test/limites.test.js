'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { limitar, LIMITES } = require('../limites');
const timestamp = { fromMillis: (ms) => ms };
const hoje = new Date('2026-01-01T23:59:00Z');

function bancoFake() {
  const docs = new Map();
  return { docs, collection(nome) {
    assert.equal(nome, '_limitesMapa');
    return { doc: (id) => id };
  }, async runTransaction(fn) {
    await fn({ get: async (id) => ({ exists: docs.has(id), data: () => docs.get(id) }),
      set: (id, dados) => docs.set(id, dados) });
  } };
}
test('limites de busca e rota por UID', async () => {
  const db = bancoFake();
  for (const operacao of ['busca', 'rota']) {
    for (let i = 0; i < LIMITES[operacao]; i++) await limitar(db, 'u1', operacao, timestamp, hoje);
    await assert.rejects(limitar(db, 'u1', operacao, timestamp, hoje), { codigo: 'resource-exhausted' });
    await limitar(db, 'u2', operacao, timestamp, hoje);
  }
  assert.equal(db.docs.size, 4);
  assert.deepEqual([...db.docs.values()].map((d) => d.total), [30, 1, 20, 1]);
});
test('dia UTC, expiracao e contador corrompido', async () => {
  const db = bancoFake();
  await limitar(db, 'u1', 'busca', timestamp, hoje);
  const [id, dado] = [...db.docs.entries()][0];
  assert.equal(dado.expiraEm, hoje.getTime() + 172800000);
  assert.match(id, /^[a-f0-9]{64}$/);
  await limitar(db, 'u1', 'busca', timestamp, new Date('2026-01-02T00:01:00Z'));
  assert.equal(db.docs.size, 2);
  db.docs.set(id, { total: -1 });
  await assert.rejects(limitar(db, 'u1', 'busca', timestamp, hoje), { codigo: 'internal' });
});
test('rejeita operacao e UID invalidos', async () => {
  const db = bancoFake();
  await assert.rejects(limitar(db, '', 'busca', timestamp, hoje), TypeError);
  await assert.rejects(limitar(db, 'u1', 'desconhecida', timestamp, hoje), TypeError);
  assert.equal(db.docs.size, 0);
});
