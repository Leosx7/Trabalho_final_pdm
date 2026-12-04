'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { coordenada, validarBusca, validarRota } = require('../validacao');
const centro = { lat: -5, lng: -42 };

test('busca normaliza texto e coordenadas', () => {
  assert.deepEqual(validarBusca({ texto: ' academia ', centro }), {
    texto: 'academia', centro: { latitude: -5, longitude: -42 },
  });
});
test('rejeita buscas vazias, extensas e sem centro', () => {
  for (const texto of ['', '  ', 'ab', 'a'.repeat(151), null, 42]) {
    assert.throws(() => validarBusca({ texto, centro }), TypeError);
  }
  assert.throws(() => validarBusca({ texto: 'academia' }), TypeError);
});
test('coordenadas finitas e dentro dos limites', () => {
  assert.deepEqual(coordenada({ lat: -90, lng: 180 }), { latitude: -90, longitude: 180 });
  for (const ponto of [null, {}, { lat: '5', lng: 0 }, { lat: NaN, lng: 0 },
    { lat: 0, lng: Infinity }, { lat: 91, lng: 0 }, { lat: 0, lng: -181 }]) {
    assert.throws(() => coordenada(ponto), TypeError);
  }
});
test('rota aceita carro e caminhada, rejeita modo e origem iguais', () => {
  const destino = { lat: -6, lng: -42 };
  for (const modo of ['DRIVE', 'WALK']) {
    assert.equal(validarRota({ origem: centro, destino, modo }).modo, modo);
  }
  assert.throws(() => validarRota({ origem: centro, destino, modo: 'FLY' }), TypeError);
  assert.throws(() => validarRota({ origem: centro, destino: centro, modo: 'WALK' }), TypeError);
});
