import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../services/api_config.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  late Future<Map<String, dynamic>> _futureReports;

  @override
  void initState() {
    super.initState();
    _futureReports = _fetchReports();
  }

  Future<Map<String, dynamic>> _fetchReports() async {
    final url = Uri.parse('$apiBaseUrl/reports_summary.php');
    final res = await http.get(url);

    if (res.statusCode == 200) {
      return jsonDecode(res.body) as Map<String, dynamic>;
    } else {
      throw Exception('Error al cargar reportes');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return RefreshIndicator(
      onRefresh: () async {
        setState(() {
          _futureReports = _fetchReports();
        });
      },
      child: FutureBuilder<Map<String, dynamic>>(
        future: _futureReports,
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
          final ventasPorDia =
              (data['ventas_por_dia'] as List?) ?? <dynamic>[];
          final topProductos =
              (data['productos_mas_vendidos'] as List?) ?? <dynamic>[];

          // Para calcular un máximo relativo (para la barra visual)
          double maxVentas = 0;
          for (var v in ventasPorDia) {
            final m = v as Map<String, dynamic>;
            final total = m['total'];
            final value = total is num
                ? total.toDouble()
                : double.tryParse(total.toString()) ?? 0.0;
            if (value > maxVentas) maxVentas = value;
          }

          int maxCantidad = 0;
          for (var p in topProductos) {
            final m = p as Map<String, dynamic>;
            final cant = m['cantidad'];
            final value =
                cant is num ? cant.toInt() : int.tryParse(cant.toString()) ?? 0;
            if (value > maxCantidad) maxCantidad = value;
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Reportes & análisis',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'Revisa el comportamiento de tus ventas y los productos más pedidos.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey.shade600,
                    ),
              ),
              const SizedBox(height: 16),

              // Ventas por día
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: cs.primary.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.calendar_month,
                              color: cs.primary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'Ventas por día (últimos 7 días)',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (ventasPorDia.isEmpty)
                        const Text('No hay datos disponibles')
                      else
                        Column(
                          children: ventasPorDia.map((v) {
                            final m = v as Map<String, dynamic>;
                            final fecha = m['fecha'].toString();
                            final totalRaw = m['total'];
                            final totalValue = totalRaw is num
                                ? totalRaw.toDouble()
                                : double.tryParse(totalRaw.toString()) ?? 0.0;
                            final factor = maxVentas > 0
                                ? (totalValue / maxVentas).clamp(0.1, 1.0)
                                : 0.0;

                            return Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 4.0),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          fecha,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w500),
                                        ),
                                        const SizedBox(height: 4),
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          child: Container(
                                            height: 8,
                                            color: Colors.grey.shade200,
                                            child: FractionallySizedBox(
                                              alignment: Alignment.centerLeft,
                                              widthFactor: factor,
                                              child: Container(
                                                color: cs.primary,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'S/ ${totalValue.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Productos más vendidos
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.orange.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.local_florist,
                              color: Colors.orange,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'Productos más vendidos',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (topProductos.isEmpty)
                        const Text('No hay datos disponibles')
                      else
                        Column(
                          children: topProductos.asMap().entries.map((entry) {
                            final idx = entry.key;
                            final m = entry.value as Map<String, dynamic>;
                            final nombre = m['nombre'].toString();
                            final cantRaw = m['cantidad'];
                            final cantidad = cantRaw is num
                                ? cantRaw.toInt()
                                : int.tryParse(cantRaw.toString()) ?? 0;
                            final factor = maxCantidad > 0
                                ? (cantidad / maxCantidad).clamp(0.15, 1.0)
                                : 0.0;

                            Color barColor;
                            if (idx == 0) {
                              barColor = Colors.green;
                            } else if (idx == 1) {
                              barColor = Colors.blue;
                            } else {
                              barColor = Colors.orange;
                            }

                            return Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 4.0),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 13,
                                    backgroundColor:
                                        barColor.withOpacity(0.1),
                                    child: Text(
                                      (idx + 1).toString(),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: barColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          nombre,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          child: Container(
                                            height: 8,
                                            color: Colors.grey.shade200,
                                            child: FractionallySizedBox(
                                              alignment: Alignment.centerLeft,
                                              widthFactor: factor,
                                              child: Container(
                                                color: barColor,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'x$cantidad',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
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
