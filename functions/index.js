'use strict';

const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { defineSecret } = require('firebase-functions/params');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore, Timestamp } = require('firebase-admin/firestore');
const { ErroMapa } = require('./erros');
const { validarBusca, validarRota } = require('./validacao');
const { limitar } = require('./limites');
const { criarMapsService } = require('./maps_service');

initializeApp();
const mapsKey = defineSecret('MAPS_SERVER_KEY');
const opcoes = {
  region: 'us-central1',
  secrets: [mapsKey],
  maxInstances: 3,
  concurrency: 10,
  timeoutSeconds: 30,
};

function executar(operacao, validar, consultar) {
  return onCall(opcoes, async (req) => {
    if (!req.auth?.uid) throw new HttpsError('unauthenticated', 'Entre na sua conta.');
    let dados;
    try {
      dados = validar(req.data);
    } catch (_) {
      throw new HttpsError('invalid-argument', 'Dados inválidos.');
    }
    const emulador = process.env.FUNCTIONS_EMULATOR === 'true';
    // Falha fechada: não acessar Firestore remoto com Functions emulado.
    if (emulador && !process.env.FIRESTORE_EMULATOR_HOST) {
      throw new HttpsError('failed-precondition', 'Inicie também o emulador Firestore.');
    }
    // Chamadas externas no emulador exigem opção explícita em functions/.env.local.
    const simulado = emulador && process.env.MAPS_ALLOW_REAL_API !== 'true';
    try {
      const chave = simulado ? undefined : mapsKey.value();
      if (!simulado && (typeof chave !== 'string' || !chave.trim())) {
        throw new ErroMapa('failed-precondition', 'Serviço de mapas não configurado.');
      }
      await limitar(getFirestore(), req.auth.uid, operacao, Timestamp);
      const service = criarMapsService({ chave, simulado });
      return await service[consultar](dados);
    } catch (erro) {
      if (erro instanceof ErroMapa) throw new HttpsError(erro.codigo, erro.message);
      // Não registrar dados da requisição, segredos nem respostas externas.
      console.error('Falha interna no módulo de mapas.');
      throw new HttpsError('internal', 'Não foi possível concluir a consulta.');
    }
  });
}

exports.buscarLocais = executar('busca', validarBusca, 'buscarLocais');
exports.calcularRota = executar('rota', validarRota, 'calcularRota');
