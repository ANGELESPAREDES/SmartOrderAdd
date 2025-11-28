import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../services/api_config.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:typed_data';


class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  late Future<List<dynamic>> _futureProducts;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _futureProducts = _fetchProducts();
  }

  Future<List<dynamic>> _fetchProducts({String query = ''}) async {
    final uri = Uri.parse('$apiBaseUrl/products_list.php?q=$query');

    final res = await http.get(uri);

    debugPrint('GET $uri');
    debugPrint('STATUS: ${res.statusCode}');
    debugPrint('BODY: ${res.body}');

    if (res.statusCode == 200) {
      final decoded = jsonDecode(res.body);
      if (decoded is List) return decoded;
      return [];
    } else {
      throw Exception('Error HTTP ${res.statusCode} al cargar productos');
    }
  }

  Future<void> _saveProduct(Map<String, dynamic> product) async {
    final uri = Uri.parse('$apiBaseUrl/product_save.php');
    final res = await http.post(
      uri,
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: jsonEncode(product),
    );

    debugPrint('POST $uri');
    debugPrint('STATUS: ${res.statusCode}');
    debugPrint('BODY: ${res.body}');

    if (res.statusCode == 200) {
      final decoded = jsonDecode(res.body);
      if (decoded is Map && decoded['success'] == true) {
        // refrescamos lista
        setState(() {
          _futureProducts = _fetchProducts(
            query: _searchController.text.trim(),
          );
        });
        return;
      }
      throw Exception(decoded['message'] ?? 'Error al guardar producto');
    } else {
      throw Exception('Error HTTP ${res.statusCode} al guardar producto');
    }
  }

  Future<void> _deleteProduct(int id) async {
    final uri = Uri.parse('$apiBaseUrl/product_delete.php');
    final res = await http.post(
      uri,
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: jsonEncode({'id': id}),
    );

    debugPrint('POST $uri (delete)');
    debugPrint('STATUS: ${res.statusCode}');
    debugPrint('BODY: ${res.body}');

    if (res.statusCode == 200) {
      final decoded = jsonDecode(res.body);
      if (decoded is Map && decoded['success'] == true) {
        setState(() {
          _futureProducts = _fetchProducts(
            query: _searchController.text.trim(),
          );
        });
        return;
      }
      throw Exception(decoded['message'] ?? 'Error al eliminar producto');
    } else {
      throw Exception('Error HTTP ${res.statusCode} al eliminar producto');
    }
  }

  void _onSearch() {
    setState(() {
      _futureProducts = _fetchProducts(
        query: _searchController.text.trim(),
      );
    });
  }

  void _openProductForm({Map<String, dynamic>? product}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: _ProductForm(
            initialData: product,
            onSave: (data) async {
              Navigator.of(ctx).pop();
              try {
                await _saveProduct(data);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(product == null
                          ? 'Producto creado'
                          : 'Producto actualizado'),
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e')),
                  );
                }
              }
            },
          ),
        );
      },
    );
  }

  void _confirmDelete(Map<String, dynamic> product) async {
    final id = product['id'];
    final nombre = product['nombre'] ?? '';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar producto'),
        content: Text('¿Seguro que deseas eliminar "$nombre"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (ok == true && id != null) {
      try {
        await _deleteProduct(id is int ? id : int.tryParse(id.toString()) ?? 0);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Producto eliminado')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      }
    }
  }
@override
Widget build(BuildContext context) {
  return Stack(
    children: [
      Column(
        children: [
          // Buscador
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: 'Buscar producto...',
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 0),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _onSearch();
                        },
                      ),
                    ),
                    onSubmitted: (_) => _onSearch(),
                  ),
                ),
              ],
            ),
          ),

          // Lista
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                setState(() {
                  _futureProducts = _fetchProducts(
                    query: _searchController.text.trim(),
                  );
                });
              },
              child: FutureBuilder<List<dynamic>>(
                future: _futureProducts,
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

                  final products = snapshot.data ?? [];

                  if (products.isEmpty) {
                    return ListView(
                      children: const [
                        SizedBox(height: 80),
                        Center(child: Text('No hay productos')),
                      ],
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 80),
                    itemCount: products.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final p = products[index] as Map<String, dynamic>;
                      final nombre = p['nombre'] ?? '';
                      final precio = p['precio_normal'] ?? 0;
                      final oferta = p['precio_oferta'];
                      final stock = p['stock'] ?? 0;
                      final stockMin = p['stock_minimo'] ?? 0;
                      final activo = (p['activo'] ?? 1) == 1;

                      Color stockColor = Colors.green;
                      String stockText = 'Stock suficiente';
                      if (stock <= stockMin) {
                        stockColor = Colors.red;
                        stockText = 'Stock crítico';
                      } else if (stock <= stockMin + 2) {
                        stockColor = Colors.orange;
                        stockText = 'Stock bajo';
                      }

                      // 👇 NUEVO: imagen principal
                      final img = p['imagen_principal']?.toString() ?? '';
                      final String imageUrl =
                          img.isNotEmpty ? '$apiBaseUrl/$img' : '';

                      Widget thumb;
                      if (imageUrl.isNotEmpty) {
                        thumb = ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            imageUrl,
                            width: 44,
                            height: 44,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) {
                              return Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  color: Colors.green.withOpacity(0.1),
                                ),
                                child: const Icon(
                                  Icons.local_florist,
                                  color: Colors.green,
                                ),
                              );
                            },
                          ),
                        );
                      } else {
                        thumb = Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: Colors.green.withOpacity(0.1),
                          ),
                          child: const Icon(
                            Icons.local_florist,
                            color: Colors.green,
                          ),
                        );
                      }

                      return Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => _openProductForm(product: p),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // 👇 miniatura
                                thumb,
                                const SizedBox(width: 12),

                                // Info principal
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              nombre.toString(),
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: activo
                                                  ? Colors.green.shade50
                                                  : Colors.red.shade50,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              activo
                                                  ? 'Activo'
                                                  : 'Inactivo',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: activo
                                                    ? Colors.green.shade700
                                                    : Colors.red.shade700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Text(
                                            'S/ $precio',
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          if (oferta != null)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                  left: 6),
                                              child: Text(
                                                'Oferta: S/ $oferta',
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  color: Colors.redAccent,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.inventory_2,
                                            size: 16,
                                            color: stockColor,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            'Stock: $stock',
                                            style:
                                                const TextStyle(fontSize: 13),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            stockText,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: stockColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),

                                // Menú acciones
                                PopupMenuButton<String>(
                                  onSelected: (value) {
                                    if (value == 'edit') {
                                      _openProductForm(product: p);
                                    } else if (value == 'delete') {
                                      _confirmDelete(p);
                                    }
                                  },
                                  itemBuilder: (ctx) => const [
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: Row(
                                        children: [
                                          Icon(Icons.edit, size: 18),
                                          SizedBox(width: 8),
                                          Text('Editar'),
                                        ],
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Row(
                                        children: [
                                          Icon(Icons.delete, size: 18),
                                          SizedBox(width: 8),
                                          Text('Eliminar'),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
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
      ),

      // Botón flotante para "Nuevo"
      Positioned(
        bottom: 16,
        right: 16,
        child: FloatingActionButton.extended(
          onPressed: () => _openProductForm(),
          icon: const Icon(Icons.add),
          label: const Text('Nuevo'),
        ),
      ),
    ],
  );
}
}
/// Formulario de crear/editar producto, usado dentro del bottom sheet.
class _ProductForm extends StatefulWidget {
  final Map<String, dynamic>? initialData;
  final Future<void> Function(Map<String, dynamic> data) onSave;

  const _ProductForm({
    required this.initialData,
    required this.onSave,
  });

  @override
  State<_ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<_ProductForm> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameCtrl;
  late TextEditingController _priceCtrl;
  late TextEditingController _offerCtrl;
  late TextEditingController _stockCtrl;
  late TextEditingController _stockMinCtrl;

  bool _activo = true;
  bool _saving = false;

  // 👇 ImagePicker y lista de imágenes
  final ImagePicker _picker = ImagePicker();
  List<XFile> _images = [];

  @override
  void initState() {
    super.initState();
    final p = widget.initialData;

    _nameCtrl =
        TextEditingController(text: p != null ? (p['nombre'] ?? '') : '');
    _priceCtrl = TextEditingController(
        text: p != null ? (p['precio_normal']?.toString() ?? '') : '');
    _offerCtrl = TextEditingController(
        text: p != null ? (p['precio_oferta']?.toString() ?? '') : '');
    _stockCtrl = TextEditingController(
        text: p != null ? (p['stock']?.toString() ?? '') : '');
    _stockMinCtrl = TextEditingController(
        text: p != null ? (p['stock_minimo']?.toString() ?? '') : '');
    _activo = p != null ? ((p['activo'] ?? 1) == 1) : true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _offerCtrl.dispose();
    _stockCtrl.dispose();
    _stockMinCtrl.dispose();
    super.dispose();
  }

  // ====== SELECCIÓN DE IMÁGENES ======

  Future<void> _pickFromGallery() async {
    try {
      final List<XFile> picked = await _picker.pickMultiImage(
        imageQuality: 80,
      );

      if (picked.isNotEmpty) {
        setState(() {
          _images = picked;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al seleccionar imágenes: $e')),
      );
    }
  }

  Future<void> _pickFromCamera() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
      );

      if (photo != null) {
        setState(() {
          _images.add(photo);
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al tomar foto: $e')),
      );
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final nombre = _nameCtrl.text.trim();
    final precio = double.tryParse(_priceCtrl.text.trim()) ?? 0;
    final ofertaText = _offerCtrl.text.trim();
    final oferta =
        ofertaText.isEmpty ? null : double.tryParse(ofertaText) ?? null;
    final stock = int.tryParse(_stockCtrl.text.trim()) ?? 0;
    final stockMin = int.tryParse(_stockMinCtrl.text.trim()) ?? 0;

    final data = <String, dynamic>{
      'nombre': nombre,
      'precio_normal': precio,
      'precio_oferta': oferta,
      'stock': stock,
      'stock_minimo': stockMin,
      'activo': _activo ? 1 : 0,
    };

    // Si estamos editando, incluir el id
    if (widget.initialData != null && widget.initialData!['id'] != null) {
      data['id'] = widget.initialData!['id'];
    }

    // 👇 Imágenes en base64 si hay
    if (_images.isNotEmpty) {
      final List<String> base64Images = [];
      for (final img in _images) {
        final bytes = await img.readAsBytes(); // lee bytes del archivo
        base64Images.add(base64Encode(bytes)); // sin cabecera data:image/...
      }
      data['imagenes'] = base64Images;
      debugPrint('Enviando ${base64Images.length} imagen(es) en JSON');
    } else {
      debugPrint('No hay imágenes seleccionadas');
    }

    setState(() => _saving = true);
    try {
      await widget.onSave(data);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initialData != null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              Text(
                isEdit ? 'Editar producto' : 'Nuevo producto',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nombre',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Ingresa un nombre' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Precio normal',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Requerido';
                        }
                        if (double.tryParse(v) == null) {
                          return 'Número inválido';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _offerCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Precio oferta (opcional)',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _stockCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Stock',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: false),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _stockMinCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Stock mínimo',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: false),
                    ),
                  ),
                ],
              ),

              // ====== BLOQUE DE IMÁGENES ======
              const SizedBox(height: 12),
              const Text(
                'Imágenes del producto',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  ElevatedButton.icon(
                    onPressed: _pickFromGallery,
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Galería'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: _pickFromCamera,
                    icon: const Icon(Icons.photo_camera),
                    label: const Text('Cámara'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_images.isNotEmpty)
                SizedBox(
                  height: 80,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _images.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (ctx, i) {
                      return Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(
                              File(_images[i].path),
                              fit: BoxFit.cover,
                              width: 80,
                              height: 80,
                            ),
                          ),
                          Positioned(
                            right: 2,
                            top: 2,
                            child: InkWell(
                              onTap: () {
                                setState(() {
                                  _images.removeAt(i);
                                });
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.all(2),
                                child: const Icon(
                                  Icons.close,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              // ====== FIN BLOQUE IMÁGENES ======

              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Producto activo'),
                value: _activo,
                onChanged: (v) => setState(() => _activo = v),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : _submit,
                  icon: _saving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: Text(
                    _saving
                        ? 'Guardando...'
                        : (isEdit ? 'Guardar cambios' : 'Crear producto'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

