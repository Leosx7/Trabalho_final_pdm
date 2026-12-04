'use strict';

const { createHash } = require('node:crypto');
const { ErroMapa } = require('./erros');

const LIMITES = Object.freeze({ busca: 30, rota: 20 });

// Conta tentativas válidas por UID, operação e dia UTC, inclusive falhas externas.
// Não substitui App Check, cotas globais ou controles de faturamento.
async function limitar(db, uid, operacao, timestamp, agora = new Date()) {
  const max = LIMITES[operacao];
  if (!Number.isInteger(max) || typeof uid !== 'string' || !uid) {
    throw new TypeError('Contador inválido.');
  }
  const hoje = agora.toISOString().slice(0, 10);
  const id = createHash('sha256')
    .update(JSON.stringify([uid, hoje, operacao]))
    .digest('hex');
  const ref = db.collection('_limitesMapa').doc(id);
  await db.runTransaction(async (tx) => {
    const doc = await tx.get(ref);
    const total = doc.exists ? doc.data()?.total : 0;
    if (!Number.isSafeInteger(total) || total < 0) {
      throw new ErroMapa('internal', 'Não foi possível verificar o limite.');
    }
    if (total >= max) {
      throw new ErroMapa('resource-exhausted', 'Limite diário atingido.');
    }
    tx.set(ref, {
      total: total + 1,
      expiraEm: timestamp.fromMillis(agora.getTime() + 172800000),
    });
  });
}

module.exports = { LIMITES, limitar };
