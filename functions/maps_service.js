'use strict';

const { ErroMapa } = require('./erros');
const { coordenada } = require('./validacao');

const PLACES_URL = 'https://places.googleapis.com/v1/places:searchText';
const ROUTES_URL = 'https://routes.googleapis.com/directions/v2:computeRoutes';

function criarMapsService({ chave, fetchImpl = globalThis.fetch, simulado = false } = {}) {
  async function google(url, body, fields) {
    if (typeof chave !== 'string' || !chave.trim()) {
      throw new ErroMapa('failed-precondition', 'Serviço de mapas não configurado.');
    }
    try {
      const resposta = await fetchImpl(url, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': chave,
          'X-Goog-FieldMask': fields,
        },
        body: JSON.stringify(body),
        signal: AbortSignal.timeout(12000),
      });
      if (!resposta.ok) {
        throw new ErroMapa(
          resposta.status === 429 ? 'resource-exhausted' : 'unavailable',
          'Não foi possível consultar a API de mapas.',
        );
      }
      const dados = await resposta.json();
      if (!dados || typeof dados !== 'object' || Array.isArray(dados)) {
        throw new ErroMapa('unavailable', 'Resposta de mapas inválida.');
      }
      return dados;
    } catch (erro) {
      if (erro instanceof ErroMapa) throw erro;
      // Não propagar URL, corpo, chave ou mensagens da API externa.
      throw new ErroMapa('unavailable', 'Serviço de mapas temporariamente indisponível.');
    }
  }

  async function buscarLocais(dados) {
    if (simulado) {
      return {
        simulado: true,
        locais: [{
          id: 'local-ficticio-1',
          nome: 'Academia Exemplo (simulada)',
          endereco: 'Endereço fictício',
          lat: Math.max(-90, Math.min(90, dados.centro.latitude + 0.005)),
          lng: Math.max(-180, Math.min(180, dados.centro.longitude + 0.005)),
        }],
      };
    }
    const resultado = await google(PLACES_URL, {
      textQuery: dados.texto,
      languageCode: 'pt-BR',
      regionCode: 'BR',
      pageSize: 10,
      locationBias: { circle: { center: dados.centro, radius: 20000 } },
    }, 'places.id,places.displayName,places.formattedAddress,places.location');
    const places = resultado.places ?? [];
    if (!Array.isArray(places)) {
      throw new ErroMapa('unavailable', 'Resposta de busca inválida.');
    }
    const locais = [];
    for (const p of places.slice(0, 10)) {
      if (typeof p?.id !== 'string' || !p.id || !p.location) continue;
      try {
        const ponto = coordenada({ lat: p.location.latitude, lng: p.location.longitude });
        locais.push({
          id: p.id,
          nome: typeof p.displayName?.text === 'string' ? p.displayName.text : 'Local encontrado',
          endereco: typeof p.formattedAddress === 'string' ? p.formattedAddress : '',
          lat: ponto.latitude,
          lng: ponto.longitude,
        });
      } catch (_) {
        // Ignora um resultado com coordenadas inválidas.
      }
    }
    return { locais, simulado: false };
  }

  async function calcularRota(dados) {
    if (simulado) {
      return {
        simulado: true,
        distancia: 1200,
        duracao: dados.modo === 'WALK' ? 900 : 240,
        polyline: codificarPolyline([dados.origem, dados.destino]),
      };
    }
    const resultado = await google(ROUTES_URL, {
      origin: { location: { latLng: dados.origem } },
      destination: { location: { latLng: dados.destino } },
      travelMode: dados.modo,
      polylineQuality: 'OVERVIEW',
      polylineEncoding: 'ENCODED_POLYLINE',
    }, 'routes.distanceMeters,routes.duration,routes.polyline.encodedPolyline');
    const rotas = resultado.routes ?? [];
    if (!Array.isArray(rotas)) {
      throw new ErroMapa('unavailable', 'Resposta de rota inválida.');
    }
    if (!rotas.length) throw new ErroMapa('not-found', 'Rota não encontrada.');
    const r = rotas[0];
    const polyline = r?.polyline?.encodedPolyline;
    const distancia = r?.distanceMeters ?? 0;
    const duracao = r?.duration ?? '0s';
    if (typeof polyline !== 'string' || !polyline ||
        !Number.isSafeInteger(distancia) || distancia < 0 ||
        typeof duracao !== 'string' || !/^\d+(?:\.\d{1,9})?s$/.test(duracao)) {
      throw new ErroMapa('unavailable', 'Resposta de rota inválida.');
    }
    const segundos = Math.ceil(Number(duracao.slice(0, -1)));
    if (!Number.isSafeInteger(segundos)) {
      throw new ErroMapa('unavailable', 'Duração de rota inválida.');
    }
    return { distancia, duracao: segundos, polyline, simulado: false };
  }

  return { buscarLocais, calcularRota };
}

// Apenas representação fictícia: segmentos retos, não são direções de navegação.
function codificarPolyline(pontos) {
  let anteriorLat = 0;
  let anteriorLng = 0;
  let resultado = '';
  function parte(delta) {
    let valor = delta < 0 ? ~(delta << 1) : delta << 1;
    let texto = '';
    while (valor >= 0x20) {
      texto += String.fromCharCode((0x20 | (valor & 0x1f)) + 63);
      valor >>= 5;
    }
    return texto + String.fromCharCode(valor + 63);
  }
  for (const ponto of pontos) {
    const lat = Math.round(ponto.latitude * 1e5);
    const lng = Math.round(ponto.longitude * 1e5);
    resultado += parte(lat - anteriorLat) + parte(lng - anteriorLng);
    anteriorLat = lat;
    anteriorLng = lng;
  }
  return resultado;
}

module.exports = { criarMapsService };
