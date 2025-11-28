import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../services/api_config.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late Future<Map<String, dynamic>> _futureStats;

  @override
  void initState() {
    super.initState();
    _futureStats = _fetchDashboardStats();
  }

  Future<Map<String, dynamic>> _fetchDashboardStats() async {
    final url = Uri.parse('$apiBaseUrl/dashboard_stats.php');
    final res = await http.get(url);

    if (res.statusCode == 200) {
      return jsonDecode(res.body) as Map<String, dynamic>;
    } else {
      throw Exception('Error al cargar estadísticas');
    }
  }

  Color _getSemaforoColor(String semaforo) {
    switch (semaforo) {
      case 'rojo':
        return Colors.red;
      case 'amarillo':
        return Colors.amber;
      default:
        return Colors.green;
    }
  }

  String _getSemaforoTexto(String semaforo) {
    switch (semaforo) {
      case 'rojo':
        return 'Alerta roja: revisar ventas e inventario.';
      case 'amarillo':
        return 'Atención: revisa stock y promociones.';
      default:
        return 'Todo va bien. Mantén tu estrategia.';
    }
  }

  double _getHealthValue(String semaforo) {
    switch (semaforo) {
      case 'rojo':
        return 0.2;
      case 'amarillo':
        return 0.6;
      default:
        return 1.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return RefreshIndicator(
      onRefresh: () async {
        setState(() {
          _futureStats = _fetchDashboardStats();
        });
      },
      child: FutureBuilder<Map<String, dynamic>>(
        future: _futureStats,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ListView(
              children: [
                const SizedBox(height: 80),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'Error: ${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              ],
            );
          }

          final data = snapshot.data ?? {};
          final ventasRaw = data['ventas_mes'] ?? 0;
          final ventasValue = ventasRaw is num
              ? ventasRaw.toDouble()
              : double.tryParse(ventasRaw.toString()) ?? 0.0;

          final porAgotarseRaw = data['productos_por_agotarse'] ?? 0;
          final porAgotarse = porAgotarseRaw is num
              ? porAgotarseRaw.toInt()
              : int.tryParse(porAgotarseRaw.toString()) ?? 0;

          final semaforo = (data['semaforo'] ?? 'verde') as String;
          final semaforoColor = _getSemaforoColor(semaforo);
          final semaforoTexto = _getSemaforoTexto(semaforo);
          final healthValue = _getHealthValue(semaforo);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Encabezado
              Text(
                'Resumen general',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'Visión rápida del estado de tu tienda.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey.shade600,
                    ),
              ),
              const SizedBox(height: 16),

              // Tarjetas principales
              Row(
                children: [
                  Expanded(
                    child: _MetricCard(
                      title: 'Ventas del mes',
                      value: 'S/ ${ventasValue.toStringAsFixed(2)}',
                      icon: Icons.trending_up,
                      color: cs.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MetricCard(
                      title: 'Por agotarse',
                      value: '$porAgotarse',
                      icon: Icons.warning_amber_rounded,
                      color: porAgotarse > 0 ? Colors.orange : Colors.green,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Semáforo / estado general
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Estado general del negocio',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          // Semáforo
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: Colors.grey.shade100,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                _SemaforoDot(
                                  color: Colors.red,
                                  active: semaforo == 'rojo',
                                ),
                                _SemaforoDot(
                                  color: Colors.amber,
                                  active: semaforo == 'amarillo',
                                ),
                                _SemaforoDot(
                                  color: Colors.green,
                                  active: semaforo == 'verde',
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.circle,
                                        color: semaforoColor, size: 14),
                                    const SizedBox(width: 6),
                                    Text(
                                      semaforo.toUpperCase(),
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: semaforoColor,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  semaforoTexto,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                        color: Colors.grey.shade700,
                                      ),
                                ),
                                const SizedBox(height: 12),
                                // Barra de "salud" del negocio
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    height: 10,
                                    color: Colors.grey.shade300,
                                    child: FractionallySizedBox(
                                      alignment: Alignment.centerLeft,
                                      widthFactor: healthValue,
                                      child: Container(
                                        color: semaforoColor,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Espacio para futuras tarjetas (últimas ventas, top productos, etc.)
              Card(
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sugerencias rápidas',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: 8),
                      if (semaforo == 'verde') ...[
                        const Text('• Mantén stock de tus productos más vendidos.'),
                        const Text(
                            '• Puedes probar pequeñas promociones para subir el ticket promedio.'),
                      ] else if (semaforo == 'amarillo') ...[
                        const Text(
                            '• Revisa los productos por agotarse y repón stock.'),
                        const Text(
                            '• Considera promociones para rotar inventario lento.'),
                      ] else ...[
                        const Text(
                            '• Prioriza reponer productos clave sin stock.'),
                        const Text(
                            '• Revisa si hay caídas fuertes en ventas y ajusta precios/promos.'),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey.shade700,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SemaforoDot extends StatelessWidget {
  final Color color;
  final bool active;

  const _SemaforoDot({
    required this.color,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? color : color.withOpacity(0.25),
      ),
    );
  }
}
