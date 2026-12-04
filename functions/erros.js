'use strict';

class ErroMapa extends Error {
  constructor(codigo, mensagem) {
    super(mensagem);
    this.name = 'ErroMapa';
    this.codigo = codigo;
  }
}

module.exports = { ErroMapa };
