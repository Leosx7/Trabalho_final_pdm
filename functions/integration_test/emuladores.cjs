'use strict';

// Executar somente com os três emuladores locais e o projeto demo-treino-em-dia.
// Não realiza busca ou cálculo válidos: não dispara APIs externas.
const test = require('node:test');
const assert = require('node:assert/strict');
const { randomUUID } = require('node:crypto');
const projeto = 'demo-treino-em-dia';
const auth = 'http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=fake-api-key';
const functions = 'http://127.0.0.1:5001/' + projeto + '/us-central1/';
const firestore = 'http://127.0.0.1:8080/v1/projects/' + projeto + '/databases/(default)/documents/';

async function requisitar(url, method = 'GET', body, token) {
  const headers = { 'Content-Type': 'application/json' };
  if (token) headers.Authorization = 'Bearer ' + token;
  const r = await fetch(url, {
    method, headers, redirect: 'error',
    body: body === undefined ? undefined : JSON.stringify(body),
    signal: AbortSignal.timeout(15000),
  });
  return { status: r.status, dados: await r.json() };
}

test('callables e regras Firestore exigem autorização no emulador', async () => {
  for (const nome of ['buscarLocais', 'calcularRota']) {
    const r = await requisitar(functions + nome, 'POST', { data: {} });
    assert.equal(r.status, 401);
    assert.equal(r.dados.error.status, 'UNAUTHENTICATED');
  }
  const cadastro = await requisitar(auth, 'POST', {
    email: randomUUID() + '@example.test', password: 'senha-ficticia-123',
    returnSecureToken: true,
  });
  assert.equal(cadastro.status, 200);
  const token = cadastro.dados.idToken;
  assert.equal(typeof token, 'string');
  for (const nome of ['buscarLocais', 'calcularRota']) {
    const r = await requisitar(functions + nome, 'POST', { data: {} }, token);
    assert.equal(r.status, 400);
    assert.equal(r.dados.error.status, 'INVALID_ARGUMENT');
  }
  const doc = firestore + '_limitesMapa/' + randomUUID();
  const leitura = await requisitar(doc, 'GET', undefined, token);
  assert.equal(leitura.status, 403);
  const escrita = await requisitar(doc, 'PATCH',
      { fields: { total: { integerValue: '0' } } }, token);
  assert.equal(escrita.status, 403);
});
