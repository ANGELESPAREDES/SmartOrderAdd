import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../services/api_config.dart';
import 'package:intl/intl.dart';

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  String _selectedEstado = 'todos';
  late Future<List<dynamic>> _futureOrders;

  final estados = const [
    'todos',
    'nuevo',
    'pagado',
    'enviado',
    'entregado',
    'cancelado',
  ];

  @override
  void initState() {
    super.initState();
    _futureOrders = _fetchOrders();
  }

  Future<List<dynamic>> _fetchOrders() async {
    String query = '';
    if (_selectedEstado != 'todos') {
      query = '?estado=$_selectedEstado';
    }

    final url = Uri.parse('$apiBaseUrl/orders_list.php$query');
    final res = await http.get(url);

    if (res.statusCode == 200) {
      final list = jsonDecode(res.body);
      return list is List ? list : [];
    } else {
      throw Exception('Error al cargar pedidos');
    }
  }

  /// Detalle de un pedido (con items)
  Future<Map<String, dynamic>> _fetchOrderDetail(int orderId) async {
    final url = Uri.parse('$apiBaseUrl/order_detail.php?id=$orderId');
    final res = await http.get(url);

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      if (data is Map<String, dynamic>) {
        return data;
      } else {
        throw Exception('Respuesta inválida del servidor');
      }
    } else {
      throw Exception('Error HTTP ${res.statusCode} al cargar detalle');
    }
  }

  /// Actualiza estado en el backend
  Future<void> _updateOrderStatus(int orderId, String newEstado) async {
    final url = Uri.parse('$apiBaseUrl/order_update_status.php');
    final body = jsonEncode({
      'order_id': orderId,
      'estado': newEstado,
    });

    final res = await http.post(
      url,
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: body,
    );

    if (res.statusCode == 200) {
      final decoded = jsonDecode(res.body);
      if (decoded is! Map || decoded['success'] != true) {
        throw Exception(
            decoded['message'] ?? 'No se pudo actualizar el estado');
      }
    } else {
      throw Exception(
          'Error HTTP ${res.statusCode} al actualizar el estado');
    }
  }

  // ==== UI Helpers ====

  Color _estadoColor(String estado) {
    switch (estado) {
      case 'nuevo':
        return Colors.grey;
      case 'pagado':
        return Colors.blueAccent;
      case 'enviado':
        return Colors.orangeAccent;
      case 'entregado':
        return Colors.green;
      case 'cancelado':
        return Colors.redAccent;
      default:
        return Colors.black26;
    }
  }

  IconData _estadoIcon(String estado) {
    switch (estado) {
      case 'nuevo':
        return Icons.fiber_new_rounded;
      case 'pagado':
        return Icons.attach_money;
      case 'enviado':
        return Icons.local_shipping;
      case 'entregado':
        return Icons.check_circle;
      case 'cancelado':
        return Icons.cancel_rounded;
      default:
        return Icons.help_outline;
    }
  }

  String _formatDate(String dateString) {
    try {
      final dt = DateTime.parse(dateString);
      return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
    } catch (_) {
      return dateString;
    }
  }

  // ===== MODAL DETALLE DE PEDIDO =====

  Future<void> _openOrderDetail(Map<String, dynamic> o) async {
    final orderId = int.tryParse(o['id'].toString()) ?? 0;
    if (orderId <= 0) return;

    Map<String, dynamic> detail;
    try {
      detail = await _fetchOrderDetail(orderId);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al cargar detalle: $e')),
      );
      return;
    }

    if (!mounted) return;

    // Datos base
    String estadoLocal = (detail['estado'] ?? o['estado'] ?? '').toString();
    final colorEstado = _estadoColor(estadoLocal);

    final items = (detail['items'] as List?) ?? <dynamic>[];
    final total = detail['total'] ?? o['total'] ?? 0;
    final clienteNombre =
        (detail['cliente_nombre'] ?? o['cliente_nombre'] ?? '').toString();
    final clienteEmail = (detail['cliente_email'] ?? '').toString();
    final clienteTelefono = (detail['cliente_telefono'] ?? '').toString();
    final clienteDireccion = (detail['cliente_direccion'] ?? '').toString();
    final metodoPago = (detail['metodo_pago'] ?? o['metodo_pago'] ?? '').toString();
    final fecha = (detail['created_at'] ?? o['created_at'] ?? '').toString();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (ctx, scrollController) {
            return StatefulBuilder(
              builder: (ctx, setModalState) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade400,
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Icon(
                            _estadoIcon(estadoLocal),
                            color: _estadoColor(estadoLocal),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Pedido #$orderId',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: colorEstado.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  _estadoIcon(estadoLocal),
                                  size: 16,
                                  color: _estadoColor(estadoLocal),
                                ),
                                const SizedBox(width: 4),
                                DropdownButton<String>(
                                  value: estadoLocal,
                                  underline: const SizedBox(),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: _estadoColor(estadoLocal),
                                    fontWeight: FontWeight.w600,
                                  ),
                                  icon: const Icon(
                                    Icons.arrow_drop_down,
                                    size: 18,
                                  ),
                                  items: estados
                                      .where((e) => e != 'todos')
                                      .map(
                                        (e) => DropdownMenuItem(
                                          value: e,
                                          child: Text(
                                            e[0].toUpperCase() + e.substring(1),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (value) async {
                                    if (value == null) return;
                                    final old = estadoLocal;
                                    setModalState(() {
                                      estadoLocal = value;
                                    });

                                    try {
                                      await _updateOrderStatus(
                                          orderId, value);
                                      if (mounted) {
                                        setState(() {
                                          _futureOrders = _fetchOrders();
                                        });
                                      }
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                              'Estado actualizado a "$value"'),
                                        ),
                                      );
                                    } catch (e) {
                                      // revertir si falla
                                      setModalState(() {
                                        estadoLocal = old;
                                      });
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                              'Error al actualizar estado: $e'),
                                        ),
                                      );
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _formatDate(fecha),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // CLIENTE
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Datos del cliente',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text('Nombre: $clienteNombre'),
                            if (clienteEmail.isNotEmpty)
                              Text('Email: $clienteEmail'),
                            if (clienteTelefono.isNotEmpty)
                              Text('Teléfono: $clienteTelefono'),
                            if (clienteDireccion.isNotEmpty)
                              Text('Dirección: $clienteDireccion'),
                            Text('Método de pago: $metodoPago'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      const Text(
                        'Productos del pedido',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // LISTA DE ITEMS
                      Expanded(
                        child: ListView.separated(
                          controller: scrollController,
                          itemCount: items.length,
                          separatorBuilder: (_, __) =>
                              const Divider(height: 8),
                          itemBuilder: (context, index) {
                            final it =
                                items[index] as Map<String, dynamic>;
                            final nombre = it['nombre']?.toString() ?? '';
                            final cantidad = it['cantidad'] ?? 0;
                            final precio = it['precio_unitario'] ?? 0;
                            final subtotal = it['subtotal'] ?? 0;

                            return ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                nombre,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                'S/ $precio x $cantidad',
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: Text(
                                'S/ $subtotal',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      // TOTAL
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total del pedido',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            'S/ $total',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  // ========== BUILD PRINCIPAL ==========

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Column(
      children: [
        // FILTRO SUPERIOR
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          width: double.infinity,
          decoration: BoxDecoration(
            color: cs.primary.withOpacity(0.08),
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(18),
            ),
          ),
          child: Row(
            children: [
              const Text(
                'Estado: ',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: DropdownButton<String>(
                    value: _selectedEstado,
                    isExpanded: true,
                    underline: const SizedBox(),
                    items: estados
                        .map(
                          (e) => DropdownMenuItem(
                            value: e,
                            child: Text(
                              e[0].toUpperCase() + e.substring(1),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() {
                        _selectedEstado = val;
                        _futureOrders = _fetchOrders();
                      });
                    },
                  ),
                ),
              ),
            ],
          ),
        ),

        // LISTA DE PEDIDOS
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              setState(() {
                _futureOrders = _fetchOrders();
              });
            },
            child: FutureBuilder<List<dynamic>>(
              future: _futureOrders,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return ListView(
                    children: [
                      const SizedBox(height: 80),
                      Center(child: Text('Error: ${snapshot.error}')),
                    ],
                  );
                }

                final orders = snapshot.data ?? [];
                if (orders.isEmpty) {
                  return ListView(
                    children: const [
                      SizedBox(height: 80),
                      Center(child: Text('No hay pedidos')),
                    ],
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: orders.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final o = orders[index] as Map<String, dynamic>;

                    final estado = o['estado'] ?? '';
                    final color = _estadoColor(estado);

                    return Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black12.withOpacity(.05),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ListTile(
                        onTap: () => _openOrderDetail(o),
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            _estadoIcon(estado),
                            color: color,
                          ),
                        ),
                        title: Text(
                          'Pedido #${o['id']}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 6),
                            Text('Cliente: ${o['cliente_nombre']}'),
                            Text('Total: S/ ${o['total']}'),
                            Text('Pago: ${o['metodo_pago']}'),
                            Text('Fecha: ${_formatDate(o['created_at'])}'),
                          ],
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(50),
                          ),
                          child: Text(
                            estado,
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
