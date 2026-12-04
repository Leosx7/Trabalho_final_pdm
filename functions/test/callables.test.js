'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const { runInNewContext } = require('node:vm');
const { ErroMapa } = require('../erros');
const { criarMapsService } = require('../maps_service');
const codigo = readFileSync(require.resolve('../index.js'), 'utf8');
const dados = { texto: 'academia', centro: { lat: -5, lng: -42 } };
const req = { auth: { uid: 'uid-teste' }, data: dados };

function carregar({ env = {}, segredo = '', limite = false } = {}) {
  const chamadas = { segredo: 0, banco: 0, limite: 0, rede: 0 };
  class HttpsError extends Error {
    constructor(code, mensagem) { super(mensagem); this.code = code; }
  }
  const exports = {};
  const modulos = {
    'firebase-functions/v2/https': { onCall: (_opcoes, handler) => handler, HttpsError },
    'firebase-functions/params': { defineSecret: () => ({ value: () => { chamadas.segredo++; return segredo; } }) },
    'firebase-admin/app': { initializeApp() {} },
    'firebase-admin/firestore': { getFirestore: () => { chamadas.banco++; return {}; }, Timestamp: {} },
    './erros': require('../erros'), './validacao': require('../validacao'),
    './limites': { limitar: async () => { chamadas.limite++; if (limite) throw new ErroMapa('resource-exhausted', 'Limite diário atingido.'); } },
    './maps_service': { criarMapsService: (opcoes) => criarMapsService({ ...opcoes, fetchImpl: async () => { chamadas.rede++; throw new Error('Rede bloqueada no teste'); } }) },
  };
  runInNewContext(codigo, { exports, process: { env }, console, require: (nome) => {
    if (!Object.hasOwn(modulos, nome)) throw new Error('Modulo nao permitido: ' + nome);
    return modulos[nome];
  } });
  return { ...exports, chamadas };
}
test('callables exigem autenticacao e validam antes de acessar servicos', async () => {
  const f = carregar();
  await assert.rejects(f.buscarLocais({ data: dados }), { code: 'unauthenticated' });
  await assert.rejects(f.calcularRota({ data: {} }), { code: 'unauthenticated' });
  await assert.rejects(f.buscarLocais({ auth: req.auth, data: {} }), { code: 'invalid-argument' });
  assert.deepEqual(f.chamadas, { segredo: 0, banco: 0, limite: 0, rede: 0 });
});
test('emulador sem Firestore local bloqueia operacao', async () => {
  const f = carregar({ env: { FUNCTIONS_EMULATOR: 'true' } });
  await assert.rejects(f.buscarLocais(req), { code: 'failed-precondition' });
  assert.equal(f.chamadas.banco, 0);
  assert.equal(f.chamadas.segredo, 0);
});
test('emulador simula por padrao e respeita limite', async () => {
  const env = { FUNCTIONS_EMULATOR: 'true', FIRESTORE_EMULATOR_HOST: '127.0.0.1:8080' };
  const f = carregar({ env });
  assert.equal((await f.buscarLocais(req)).simulado, true);
  assert.equal((await f.calcularRota({ auth: req.auth, data: { origem: dados.centro, destino: { lat: -6, lng: -42 }, modo: 'WALK' } })).simulado, true);
  assert.deepEqual(f.chamadas, { segredo: 0, banco: 2, limite: 2, rede: 0 });
  const bloqueado = carregar({ env, limite: true });
  await assert.rejects(bloqueado.buscarLocais(req), { code: 'resource-exhausted' });
  assert.equal(bloqueado.chamadas.rede, 0);
});
test('consulta real sem segredo falha antes de acessar banco ou rede', async () => {
  const f = carregar();
  await assert.rejects(f.buscarLocais(req), { code: 'failed-precondition' });
  assert.deepEqual(f.chamadas, { segredo: 1, banco: 0, limite: 0, rede: 0 });
});
