enum EstadoUsuario {
  activo(1, 'Activo'),
  inactivo(2, 'Inactivo');

  const EstadoUsuario(this.value, this.label);

  final int value;
  final String label;

  static EstadoUsuario fromValue(int value) => EstadoUsuario.values.firstWhere(
    (item) => item.value == value,
    orElse: () => EstadoUsuario.inactivo,
  );
}

enum RolSistema {
  recepcion(1, 'Recepción'),
  tasador(2, 'Tasador'),
  revisor(3, 'Revisor'),
  administracion(4, 'Administración'),
  gerencia(5, 'Gerencia'),
  firmante(6, 'Firmante'),
  desarrollador(7, 'Desarrollador');

  const RolSistema(this.value, this.label);

  final int value;
  final String label;

  static RolSistema fromValue(int value) => RolSistema.values.firstWhere(
    (item) => item.value == value,
    orElse: () => RolSistema.recepcion,
  );

  static RolSistema? fromName(String name) {
    for (final item in RolSistema.values) {
      if (item.name.toLowerCase() == name.toLowerCase()) return item;
    }
    if (name == 'Administracion') return RolSistema.administracion;
    return null;
  }
}

enum TipoServicio {
  tasacionResidencial(1, 'Tasación residencial'),
  tasacionComercial(2, 'Tasación comercial'),
  tasacionIndustrial(3, 'Tasación industrial'),
  tasacionTerreno(4, 'Tasación de terreno'),
  peritaje(5, 'Peritaje'),
  otro(99, 'Otro');

  const TipoServicio(this.value, this.label);

  final int value;
  final String label;

  static TipoServicio fromValue(int value) => TipoServicio.values.firstWhere(
    (item) => item.value == value,
    orElse: () => TipoServicio.otro,
  );
}

enum EstadoExpediente {
  nuevo(1, 'Nuevo'),
  pendienteDocumentacion(2, 'Pendiente de documentación'),
  asignado(3, 'Asignado'),
  enInspeccion(4, 'En inspección'),
  pendientePago(5, 'Pendiente de pago'),
  enRevision(6, 'En revisión'),
  listoParaFirma(7, 'Listo para firma'),
  informePreparado(8, 'Informe preparado'),
  entregado(9, 'Entregado'),
  cancelado(10, 'Cancelado');

  const EstadoExpediente(this.value, this.label);

  final int value;
  final String label;

  static EstadoExpediente fromValue(int value) =>
      EstadoExpediente.values.firstWhere(
        (item) => item.value == value,
        orElse: () => EstadoExpediente.nuevo,
      );
}

enum EtapaExpediente {
  recepcion(1, 'Recepción'),
  documentacion(2, 'Documentación'),
  asignacion(3, 'Asignación'),
  inspeccion(4, 'Inspección'),
  analisis(5, 'Análisis'),
  revision(6, 'Revisión'),
  firma(7, 'Firma'),
  entrega(8, 'Entrega');

  const EtapaExpediente(this.value, this.label);

  final int value;
  final String label;

  static EtapaExpediente fromValue(int value) =>
      EtapaExpediente.values.firstWhere(
        (item) => item.value == value,
        orElse: () => EtapaExpediente.recepcion,
      );
}

enum EstadoAsignacion {
  activa(1, 'Activa'),
  completada(2, 'Completada'),
  devuelta(3, 'Devuelta'),
  cancelada(4, 'Cancelada');

  const EstadoAsignacion(this.value, this.label);

  final int value;
  final String label;

  static EstadoAsignacion fromValue(int value) =>
      EstadoAsignacion.values.firstWhere(
        (item) => item.value == value,
        orElse: () => EstadoAsignacion.activa,
      );
}

enum TipoMovimientoExpediente {
  creacion(1, 'Creación'),
  cambioEstado(2, 'Cambio de estado'),
  cambioEtapa(3, 'Cambio de etapa'),
  asignacion(4, 'Asignación'),
  reasignacion(5, 'Reasignación'),
  devolucion(6, 'Devolución'),
  documentacion(7, 'Documentación'),
  inspeccion(8, 'Inspección'),
  revision(9, 'Revisión'),
  firma(10, 'Firma'),
  entrega(11, 'Entrega'),
  cancelacion(12, 'Cancelación'),
  observacion(13, 'Observación');

  const TipoMovimientoExpediente(this.value, this.label);

  final int value;
  final String label;

  static TipoMovimientoExpediente fromValue(int value) =>
      TipoMovimientoExpediente.values.firstWhere(
        (item) => item.value == value,
        orElse: () => TipoMovimientoExpediente.observacion,
      );
}

enum ModuloSistema {
  firmaDigital(1, 'Firma digital');

  const ModuloSistema(this.value, this.label);

  final int value;
  final String label;

  static ModuloSistema fromValue(int value) => ModuloSistema.values.firstWhere(
    (item) => item.value == value,
    orElse: () => ModuloSistema.firmaDigital,
  );
}

enum TipoDocumento {
  cedula(1, 'Cédula'),
  rnc(2, 'RNC'),
  pasaporte(3, 'Pasaporte'),
  titulo(4, 'Título'),
  poder(5, 'Poder'),
  contrato(6, 'Contrato'),
  otro(99, 'Otro');

  const TipoDocumento(this.value, this.label);

  final int value;
  final String label;

  static TipoDocumento fromValue(int value) => TipoDocumento.values.firstWhere(
    (item) => item.value == value,
    orElse: () => TipoDocumento.otro,
  );
}

enum LadoDocumento {
  frente(1, 'Frente'),
  reverso(2, 'Reverso'),
  documentoCompleto(3, 'Documento completo');

  const LadoDocumento(this.value, this.label);

  final int value;
  final String label;

  static LadoDocumento fromValue(int value) => LadoDocumento.values.firstWhere(
    (item) => item.value == value,
    orElse: () => LadoDocumento.documentoCompleto,
  );
}

enum EstadoDocumento {
  pendiente(1, 'Pendiente'),
  recibido(2, 'Recibido'),
  validado(3, 'Validado'),
  rechazado(4, 'Rechazado');

  const EstadoDocumento(this.value, this.label);

  final int value;
  final String label;

  static EstadoDocumento fromValue(int value) =>
      EstadoDocumento.values.firstWhere(
        (item) => item.value == value,
        orElse: () => EstadoDocumento.pendiente,
      );
}

enum TipoInmueble {
  casa(1, 'Casa'),
  apartamento(2, 'Apartamento'),
  terreno(3, 'Terreno'),
  localComercial(4, 'Local comercial'),
  oficina(5, 'Oficina'),
  naveIndustrial(6, 'Nave industrial'),
  edificio(7, 'Edificio'),
  solar(8, 'Solar'),
  parqueo(9, 'Parqueo'),
  otro(99, 'Otro');

  const TipoInmueble(this.value, this.label);

  final int value;
  final String label;

  static TipoInmueble fromValue(int value) => TipoInmueble.values.firstWhere(
    (item) => item.value == value,
    orElse: () => TipoInmueble.otro,
  );
}

enum TipoCliente {
  personaFisica(1, 'Persona física'),
  personaJuridica(2, 'Persona jurídica');

  const TipoCliente(this.value, this.label);

  final int value;
  final String label;

  static TipoCliente fromValue(int value) => TipoCliente.values.firstWhere(
    (item) => item.value == value,
    orElse: () => TipoCliente.personaFisica,
  );
}

enum TipoDocumentoCliente {
  cedula(1, 'Cédula'),
  rnc(2, 'RNC'),
  pasaporte(3, 'Pasaporte');

  const TipoDocumentoCliente(this.value, this.label);

  final int value;
  final String label;

  static TipoDocumentoCliente fromValue(int value) =>
      TipoDocumentoCliente.values.firstWhere(
        (item) => item.value == value,
        orElse: () => TipoDocumentoCliente.cedula,
      );
}
