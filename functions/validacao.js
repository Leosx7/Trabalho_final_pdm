'use strict';

function coordenada(valor) {
  if (!valor || typeof valor.lat !== 'number' || typeof valor.lng !== 'number' ||
      !Number.isFinite(valor.lat) || !Number.isFinite(valor.lng) ||
      Math.abs(valor.lat) > 90 || Math.abs(valor.lng) > 180) {
    throw new TypeError('Coordenadas inválidas.');
  }
  return { latitude: valor.lat, longitude: valor.lng };
}

function validarBusca(dados) {
  const texto = typeof dados?.texto === 'string' ? dados.texto.trim() : '';
  if (texto.length < 3 || texto.length > 150) throw new TypeError('Busca inválida.');
  return { texto, centro: coordenada(dados.centro) };
}

function validarRota(dados) {
  if (!['DRIVE', 'WALK'].includes(dados?.modo)) throw new TypeError('Modo inválido.');
  const origem = coordenada(dados.origem);
  const destino = coordenada(dados.destino);
  if (origem.latitude === destino.latitude && origem.longitude === destino.longitude) {
    throw new TypeError('Origem e destino iguais.');
  }
  return { origem, destino, modo: dados.modo };
}

module.exports = { coordenada, validarBusca, validarRota };
