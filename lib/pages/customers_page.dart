import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../services/api_config.dart';

class CustomersPage extends StatefulWidget {
  const CustomersPage({super.key});

  @override
  State<CustomersPage> createState() => _CustomersPageState();
}

class _CustomersPageState extends State<CustomersPage> {
  late Future<List<dynamic>> _futureCustomers;

  @override
  void initState() {
    super.initState();
    _futureCustomers = _fetchCustomers();
  }

  Future<List<dynamic>> _fetchCustomers() async {
    final url = Uri.parse(apiUrl('customers_list.php'));
    final res = await http.get(url);

    if (res.statusCode == 200) {
      final list = jsonDecode(res.body);
      if (list is List) return list;
      return [];
    } else {
      throw Exception('Error al cargar clientes');
    }
  }

  String _getInitial(String nombre) {
    if (nombre.trim().isEmpty) return '?';
    return nombre.trim()[0].toUpperCase();
  }

  String _formatLastOrder(dynamic value) {
    if (value == null || value.toString().isEmpty) {
      return 'Sin compras registradas';
    }
    return value.toString();
  }

  // ------------------------ CREAR CUPÓN ------------------------

void _openCreateCouponDialog() {
  showDialog(
    context: context,
    builder: (ctx) {
      // Controladores
      final codeCtrl = TextEditingController();
      final descCtrl = TextEditingController();
      final valueCtrl = TextEditingController();
      final categoryCtrl = TextEditingController();

      String discountType = 'porcentaje'; // 'porcentaje' | 'fijo'
      bool sending = false;

      // Generar código automático
      void _generateCode(StateSetter setStateDialog) {
        final millis = DateTime.now().millisecondsSinceEpoch % 100000;
        final code = 'JARDIN$millis';
        setStateDialog(() {
          codeCtrl.text = code;
        });
      }

      // Enviar al backend
      Future<void> _send(StateSetter setStateDialog) async {
        try {
          // Valor numérico del descuento
          final rawValue = valueCtrl.text.trim().replaceAll(',', '.');
          final discountValue = double.tryParse(rawValue) ?? 0;

          if (discountValue <= 0) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Ingresa un valor de descuento mayor a 0.'),
              ),
            );
            return;
          }

          // Código
          String code = codeCtrl.text.trim();
          if (code.isEmpty) {
            final millis = DateTime.now().millisecondsSinceEpoch % 100000;
            code = 'JARDIN$millis';
          }

          // Armamos el body para JSON
          final body = {
            'code': code,
            'description': descCtrl.text.trim(),
            'discount_type': discountType, // 'porcentaje' o 'fijo'
            'discount_value': discountValue,
            // categoría opcional (id numérico o null = todas)
            'category_id': categoryCtrl.text.trim().isEmpty
                ? null
                : categoryCtrl.text.trim(),
          };

          setStateDialog(() => sending = true);

          final url = Uri.parse(apiUrl('coupon_create.php'));
          final res = await http.post(
            url,
            headers: {
              'Content-Type': 'application/json; charset=UTF-8',
            },
            body: jsonEncode(body),
          );

          if (res.statusCode == 200) {
            final decoded = jsonDecode(res.body);
            if (decoded is Map && decoded['success'] == true) {
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Cupón creado correctamente: ${decoded['code']}',
                  ),
                ),
              );
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    (decoded is Map && decoded['message'] != null)
                        ? decoded['message'].toString()
                        : 'No se pudo crear el cupón',
                  ),
                ),
              );
            }
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content:
                    Text('Error HTTP ${res.statusCode} al crear cupón'),
              ),
            );
          }
        } catch (e) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        } finally {
          setStateDialog(() => sending = false);
        }
      }

      return StatefulBuilder(
        builder: (ctx, setStateDialog) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text('Nuevo cupón de descuento'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Código de cupón
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: codeCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Código de cupón',
                            hintText: 'Ej: VERDE10 (o vacío para auto)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: () => _generateCode(setStateDialog),
                        tooltip: 'Generar automáticamente',
                        icon: const Icon(Icons.auto_fix_high),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Descripción / motivo
                  TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Motivo / descripción',
                      hintText:
                          'Ej: 50% de descuento en maceteros de cemento',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Tipo de descuento + valor
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: discountType,
                          decoration: const InputDecoration(
                            labelText: 'Tipo de descuento',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'porcentaje',
                              child: Text('Porcentaje (%)'),
                            ),
                            DropdownMenuItem(
                              value: 'fijo',
                              child: Text('Monto fijo (S/)'),
                            ),
                          ],
                          onChanged: (v) {
                            if (v == null) return;
                            setStateDialog(() => discountType = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: valueCtrl,
                          keyboardType:
                              const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: discountType == 'porcentaje'
                                ? 'Valor (%)'
                                : 'Valor (S/)',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Categoría (opcional)
                  TextField(
                    controller: categoryCtrl,
                    decoration: const InputDecoration(
                      labelText:
                          'ID de categoría (opcional, vacío = todas)',
                      hintText: 'Ej: 1 = maceteros, 2 = plantas…',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Este valor debe coincidir con el id de la tabla bd_categories.',
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: sending ? null : () => Navigator.of(ctx).pop(),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed:
                    sending ? null : () => _send(setStateDialog),
                child: sending
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Guardar cupón'),
              ),
            ],
          );
        },
      );
    },
  );
}


  // ------------------------ UI ------------------------

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Column(
      children: [
        // Encabezado + botón "Agregar cupón"
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Clientes',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              ElevatedButton.icon(
                onPressed: _openCreateCouponDialog,
                style: ElevatedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                icon: const Icon(Icons.card_giftcard_outlined, size: 18),
                label: const Text(
                  'Agregar cupón',
                  style: TextStyle(fontSize: 13),
                ),
              ),
            ],
          ),
        ),

        // Lista de clientes
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              setState(() {
                _futureCustomers = _fetchCustomers();
              });
            },
            child: FutureBuilder<List<dynamic>>(
              future: _futureCustomers,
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

                final customers = snapshot.data ?? [];
                if (customers.isEmpty) {
                  return ListView(
                    children: const [
                      SizedBox(height: 80),
                      Center(child: Text('No hay clientes registrados')),
                    ],
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: customers.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final c = customers[index] as Map<String, dynamic>;
                    final nombre = (c['nombre'] ?? '').toString();
                    final email = (c['email'] ?? '').toString();
                    final telefono = (c['telefono'] ?? '').toString();
                    final totalSpent = c['total_spent'] ?? 0;
                    final lastOrderAt =
                        (c['last_order_at'] ?? '').toString();
                    final totalOrdersRaw = c['total_orders'] ?? 0;
                    final totalOrders = totalOrdersRaw is num
                        ? totalOrdersRaw.toInt()
                        : int.tryParse(totalOrdersRaw.toString()) ?? 0;

                    final inicial = _getInitial(nombre);

                    final esFiel = totalOrders >= 3;
                    final badgeText = esFiel
                        ? 'Cliente fiel'
                        : (totalOrders == 0
                            ? 'Nuevo cliente'
                            : 'Cliente activo');
                    final badgeColor = esFiel
                        ? Colors.green
                        : (totalOrders == 0
                            ? Colors.blueGrey
                            : Colors.blue);

                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Avatar
                          CircleAvatar(
                            radius: 26,
                            backgroundColor: cs.primary.withOpacity(0.15),
                            child: Text(
                              inicial,
                              style: TextStyle(
                                fontSize: 20,
                                color: cs.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),

                          const SizedBox(width: 12),

                          // INFO DEL CLIENTE
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  nombre.isEmpty
                                      ? '(Sin nombre)'
                                      : nombre,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16,
                                  ),
                                ),
                                if (email.isNotEmpty)
                                  Text(email,
                                      style:
                                          const TextStyle(fontSize: 13)),
                                if (telefono.isNotEmpty)
                                  Text('Teléfono: $telefono',
                                      style: const TextStyle(fontSize: 12)),
                                const SizedBox(height: 4),
                                Text(
                                  'Total comprado: S/ $totalSpent',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'Pedidos: $totalOrders',
                                  style:
                                      const TextStyle(fontSize: 12),
                                ),
                                if (lastOrderAt.isNotEmpty)
                                  Text(
                                    'Última compra: ${_formatLastOrder(lastOrderAt)}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                              ],
                            ),
                          ),

                          const SizedBox(width: 10),

                          // Badge + botón "Cupón" (para futuro, cupón por cliente)
                          Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color:
                                      badgeColor.withOpacity(0.12),
                                  borderRadius:
                                      BorderRadius.circular(12),
                                  border: Border.all(
                                    color: badgeColor.withOpacity(0.4),
                                  ),
                                ),
                                child: Text(
                                  badgeText,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: badgeColor,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),

                            ],
                          ),
                        ],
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
