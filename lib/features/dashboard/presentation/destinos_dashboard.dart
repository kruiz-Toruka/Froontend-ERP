import 'package:material_ui/material_ui.dart';

class DashboardDestination {
  const DashboardDestination(this.label, this.icon, this.routeId);

  final String label;
  final IconData icon;
  final String routeId;
}

const seccionesMenu = ['Operación', 'Análisis', 'Finanzas', 'Administración'];

const _seccionPorRuta = {
  'dashboard': 'Operación',
  'cases': 'Operación',
  'new-case': 'Operación',
  'calendar': 'Operación',
  'reviews': 'Operación',
  'evidence': 'Operación',
  'sync-queue': 'Operación',
  'notifications': 'Operación',
  'clients': 'Operación',
  'properties': 'Operación',
  'kommo': 'Operación',
  'documents': 'Análisis',
  'comparables': 'Análisis',
  'valuation': 'Análisis',
  'reports': 'Análisis',
  'portal': 'Análisis',
  'payments': 'Finanzas',
  'admin': 'Finanzas',
  'accounting': 'Finanzas',
  'users': 'Administración',
  'roles': 'Administración',
  'audit': 'Administración',
  'settings': 'Administración',
  'field': 'Administración',
};

bool rutaTieneSeccion(String routeId) => _seccionPorRuta.containsKey(routeId);

String seccionDeRuta(String routeId) =>
    _seccionPorRuta[routeId] ?? 'Operación';

const _descripcionPorRuta = {
  'dashboard': 'Resumen de la operación: expedientes, visitas y rendimiento.',
  'cases': 'Consulta y seguimiento de expedientes activos.',
  'new-case': 'Registra un cliente, un inmueble y abre un expediente.',
  'calendar': 'Visitas agendadas y su estado.',
  'reviews': 'Expedientes que requieren revisión profesional.',
  'evidence': 'Fotos del inmueble tomadas durante la visita.',
  'sync-queue': 'Datos y fotos pendientes de enviarse al servidor.',
  'notifications': 'Avisos de asignaciones, pagos y cambios de estado.',
  'clients': 'Clientes, sus inmuebles, documentos y expedientes.',
  'properties': 'Inmuebles registrados y sus expedientes.',
  'kommo': 'Solicitudes entrantes desde Kommo.',
  'documents': 'Documentos del expediente y datos extraídos por IA.',
  'comparables': 'Inmuebles comparables para sustentar la valoración.',
  'valuation': 'Cálculo y justificación del valor del inmueble.',
  'reports': 'Informes listos para firmar y descargar.',
  'portal': 'Acceso del cliente a sus informes.',
  'payments': 'Cobros y pagos asociados a los expedientes.',
  'admin': 'Estado financiero de la compañía.',
  'accounting': 'Ingresos, egresos y comisiones del mes.',
  'users': 'Cuentas de usuario y asignación de roles.',
  'roles': 'Qué módulos ve cada rol.',
  'audit': 'Registro de acciones realizadas en el sistema.',
  'settings': 'Parámetros generales del sistema.',
  'field': 'Experiencia móvil del tasador.',
  'profile': 'Información de tu cuenta, preferencias y seguridad.',
};

String? descripcionDeRuta(String routeId) => _descripcionPorRuta[routeId];

// El backend rechaza estos módulos a cualquier otro rol.
const _soloGerencia = {'users', 'audit', 'settings', 'roles'};

// Módulos visibles según los roles; es la única fuente de verdad del menú y de la matriz de permisos.
List<DashboardDestination> destinosParaRoles(bool Function(String rol) tieneRol) {
    final destinations = <String, DashboardDestination>{};
    void include(Iterable<DashboardDestination> items) {
      for (final item in items) {
        destinations.putIfAbsent(item.routeId, () => item);
      }
    }

    final hasTasador = tieneRol('Tasador');
    final hasRevisor = tieneRol('Revisor');
    final hasRecepcion = tieneRol('Recepcion');
    final hasGeneralRole = [
      'Gerencia',
      'Administracion',
      'Firmante',
      'Desarrollador',
    ].any(tieneRol);
    final hasSpecialRole = hasTasador || hasRevisor || hasRecepcion;

    if (hasGeneralRole || !hasSpecialRole) {
      final soloGerencia = ['Gerencia', 'Desarrollador'].any(tieneRol);
      final verPagos = [
        'Gerencia',
        'Administracion',
        'Desarrollador',
      ].any(tieneRol);
      include(
        const [
          DashboardDestination(
            'Detalle',
            Icons.description_outlined,
            'detail',
          ),
          DashboardDestination(
            'Dashboard',
            Icons.grid_view_outlined,
            'dashboard',
          ),
          DashboardDestination(
            'Expedientes',
            Icons.folder_outlined,
            'cases',
          ),
          DashboardDestination(
            'Nuevo expediente',
            Icons.add_circle_outline,
            'new-case',
          ),
          DashboardDestination(
            'Agenda de visitas',
            Icons.calendar_today_outlined,
            'calendar',
          ),
          DashboardDestination(
            'Bandeja de revisión',
            Icons.assignment_outlined,
            'reviews',
          ),
          DashboardDestination(
            'Documentos e IA',
            Icons.description_outlined,
            'documents',
          ),
          DashboardDestination(
            'Comparables',
            Icons.map_outlined,
            'comparables',
          ),
          DashboardDestination(
            'Valoración',
            Icons.trending_up_outlined,
            'valuation',
          ),
          DashboardDestination(
            'Informes y firmas',
            Icons.verified_outlined,
            'reports',
          ),
          DashboardDestination('Clientes', Icons.people_outlined, 'clients'),
          DashboardDestination(
            'Inmuebles',
            Icons.apartment_outlined,
            'properties',
          ),
          DashboardDestination('Entrada Kommo', Icons.inbox_outlined, 'kommo'),
          DashboardDestination('Pagos', Icons.payments_outlined, 'payments'),
          DashboardDestination(
            'Finanzas',
            Icons.account_balance_outlined,
            'admin',
          ),
          DashboardDestination(
            'Contabilidad',
            Icons.receipt_long_outlined,
            'accounting',
          ),
          DashboardDestination(
            'Usuarios y roles',
            Icons.manage_accounts_outlined,
            'users',
          ),
          DashboardDestination(
            'Roles y permisos',
            Icons.admin_panel_settings_outlined,
            'roles',
          ),
          DashboardDestination('Auditoría', Icons.history_outlined, 'audit'),
          DashboardDestination(
            'Configuración',
            Icons.settings_outlined,
            'settings',
          ),
          DashboardDestination(
            'App del tasador',
            Icons.phone_android_outlined,
            'field',
          ),
          DashboardDestination(
            'Notificaciones',
            Icons.notifications_outlined,
            'notifications',
          ),
          DashboardDestination(
            'Portal del cliente',
            Icons.public_outlined,
            'portal',
          ),
        ].where(
          (item) =>
              (verPagos ||
                  (item.routeId != 'payments' &&
                      item.routeId != 'admin' &&
                      item.routeId != 'accounting')) &&
              (soloGerencia || !_soloGerencia.contains(item.routeId)),
        ),
      );
    }

    if (hasTasador) {
      include(const [
        DashboardDestination('Detalle', Icons.description_outlined, 'detail'),
        DashboardDestination(
          'Mis visitas',
          Icons.location_on_outlined,
          'calendar',
        ),
        DashboardDestination('Expedientes', Icons.folder_outlined, 'cases'),
        DashboardDestination(
          'Evidencias',
          Icons.photo_camera_outlined,
          'evidence',
        ),
        DashboardDestination('Sincronizar', Icons.sync_outlined, 'sync-queue'),
      ]);
    }
    if (hasRevisor) {
      include(const [
        DashboardDestination('Detalle', Icons.description_outlined, 'detail'),
        DashboardDestination('Bandeja', Icons.assignment_outlined, 'reviews'),
        DashboardDestination('Expedientes', Icons.folder_outlined, 'cases'),
        DashboardDestination(
          'Documentos e IA',
          Icons.description_outlined,
          'documents',
        ),
        DashboardDestination('Informes', Icons.verified_outlined, 'reports'),
        DashboardDestination(
          'Notificaciones',
          Icons.notifications_outlined,
          'notifications',
        ),
      ]);
    }
    if (hasRecepcion) {
      include(const [
        DashboardDestination('Detalle', Icons.description_outlined, 'detail'),
        DashboardDestination('Expedientes', Icons.folder_outlined, 'cases'),
        DashboardDestination(
          'Nuevo expediente',
          Icons.add_circle_outline,
          'new-case',
        ),
        DashboardDestination('Clientes', Icons.people_outlined, 'clients'),
        DashboardDestination(
          'Inmuebles',
          Icons.apartment_outlined,
          'properties',
        ),
        DashboardDestination(
          'Agenda',
          Icons.calendar_today_outlined,
          'calendar',
        ),
        DashboardDestination('Pagos', Icons.payments_outlined, 'payments'),
        DashboardDestination('Entrada Kommo', Icons.inbox_outlined, 'kommo'),
      ]);
    }
    return destinations.values.toList(growable: false);
}
