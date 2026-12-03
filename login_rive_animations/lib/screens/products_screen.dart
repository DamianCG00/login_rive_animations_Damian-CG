import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import '../services/x_auth_service.dart';
import 'login_screen.dart';
import 'settings_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  static String get baseUrl =>
      kIsWeb ? 'http://localhost:8090' : 'http://10.0.2.2:8090';

  String _activeEndpoint = '/products';
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();
  late Future<List<dynamic>> _productsFuture;

  final List<Map<String, String>> _endpoints = const [
    {'label': 'Todos', 'path': '/products'},
    {'label': 'Frutas y verduras', 'path': '/products/category/1'},
    {'label': 'Lácteos', 'path': '/products/category/2'},
    {'label': 'Bebidas', 'path': '/products/category/3'},
  ];

  final List<Map<String, dynamic>> _categories = const [
    {'id': 1, 'name': 'Frutas y verduras'},
    {'id': 2, 'name': 'Lácteos'},
    {'id': 3, 'name': 'Bebidas'},
  ];

  @override
  void initState() {
    super.initState();
    _productsFuture = fetchProducts();
  }

  Future<List<dynamic>> fetchProducts() async {
    final response = await http.get(Uri.parse('$baseUrl$_activeEndpoint'));

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else if (response.statusCode == 404) {
      return [];
    } else {
      throw Exception('Error al cargar productos de la API');
    }
  }

  void _reloadProducts() {
    setState(() {
      _productsFuture = fetchProducts();
    });
  }

  Future<void> _saveProduct({
    int? productId,
    required String name,
    required int categoryId,
    required double price,
    required int stock,
    required String imageUrl,
  }) async {
    final isEdit = productId != null;
    final uri = isEdit
        ? Uri.parse('$baseUrl/products/$productId')
        : Uri.parse('$baseUrl/products');

    final payload = jsonEncode({
      if (isEdit) 'productId': productId,
      'name': name,
      'categoryId': categoryId,
      'price': price,
      'stock': stock,
      'active': true,
      'imageUrl': imageUrl.isEmpty ? null : imageUrl,
    });

    final headers = {'Content-Type': 'application/json'};

    final response = isEdit
        ? await http.put(uri, headers: headers, body: payload)
        : await http.post(uri, headers: headers, body: payload);

    if (response.statusCode == 200 || response.statusCode == 201) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEdit
                ? 'Producto actualizado correctamente'
                : 'Producto creado correctamente',
          ),
          backgroundColor: Colors.green,
        ),
      );
      _reloadProducts();
    } else {
      throw Exception('Código ${response.statusCode}');
    }
  }

  Future<void> _deleteProduct(int productId, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Eliminar producto'),
          content: Text('¿Deseas eliminar "$name" del catálogo?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/products/$productId'),
      );
      if (response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Producto eliminado del catálogo'),
            backgroundColor: Colors.orange,
          ),
        );
        _reloadProducts();
      } else {
        throw Exception('Código ${response.statusCode}');
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo eliminar el producto'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _showProductFormDialog({Map<String, dynamic>? product}) async {
    final isEdit = product != null;
    final nameCtrl = TextEditingController(
      text: product?['name']?.toString() ?? '',
    );
    final priceCtrl = TextEditingController(
      text: product?['price']?.toString() ?? '',
    );
    final stockCtrl = TextEditingController(
      text: product?['stock']?.toString() ?? '',
    );
    final imageUrlCtrl = TextEditingController(
      text: product?['imageUrl']?.toString() ?? '',
    );

    int selectedCategoryId = 1;
    if (product != null && product['categoryId'] != null) {
      final parsedCat = int.tryParse(product['categoryId'].toString());
      if (parsedCat != null &&
          _categories.any((c) => c['id'] == parsedCat)) {
        selectedCategoryId = parsedCat;
      }
    }

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(isEdit ? 'Editar producto' : 'Nuevo producto'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nombre del producto',
                        prefixIcon: Icon(Icons.shopping_bag_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      initialValue: selectedCategoryId,
                      decoration: const InputDecoration(
                        labelText: 'Categoría',
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      items: _categories.map((cat) {
                        return DropdownMenuItem<int>(
                          value: cat['id'] as int,
                          child: Text(cat['name'].toString()),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() {
                            selectedCategoryId = val;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: priceCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Precio',
                        prefixIcon: Icon(Icons.attach_money),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: stockCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Cantidad en stock',
                        prefixIcon: Icon(Icons.inventory_2_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: imageUrlCtrl,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: 'URL de imagen (Supabase Storage)',
                        hintText: 'https://.../storage/v1/object/public/productos/...',
                        prefixIcon: Icon(Icons.image_outlined),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final name = nameCtrl.text.trim();
                    final price = double.tryParse(priceCtrl.text.trim());
                    final stock = int.tryParse(stockCtrl.text.trim());
                    final imageUrl = imageUrlCtrl.text.trim();

                    if (name.isEmpty || price == null || stock == null) {
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Completa nombre, precio válido y stock entero',
                          ),
                          backgroundColor: Colors.redAccent,
                        ),
                      );
                      return;
                    }

                    Navigator.pop(dialogContext);

                    try {
                      final rawId = product?['productId'];
                      final parsedId = rawId is int
                          ? rawId
                          : int.tryParse(rawId?.toString() ?? '');
                      await _saveProduct(
                        productId: isEdit ? parsedId : null,
                        name: name,
                        categoryId: selectedCategoryId,
                        price: price,
                        stock: stock,
                        imageUrl: imageUrl,
                      );
                    } catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        const SnackBar(
                          content: Text('Error al guardar el producto en la API'),
                          backgroundColor: Colors.redAccent,
                        ),
                      );
                    }
                  },
                  child: Text(isEdit ? 'Actualizar' : 'Crear'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _signOut() async {
    XAuthService.signOut();
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Widget _buildErrorView(Object? error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 64,
              color: Colors.deepPurple.shade300,
            ),
            const SizedBox(height: 16),
            const Text(
              'No se pudo cargar el catálogo',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Verifica que el servidor Spring Boot esté activo en $baseUrl',
              style: const TextStyle(color: Colors.black54, fontSize: 13),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _reloadProducts,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductCard(Map<String, dynamic> product) {
    final rawId = product['productId'];
    final productId = rawId is int
        ? rawId
        : int.tryParse(rawId?.toString() ?? '0') ?? 0;
    final name = product['name']?.toString() ?? 'Producto';
    final categoryName = product['category'] != null
        ? product['category']['category'].toString()
        : 'Sin categoría';
    final rawPrice = product['price'];
    final price = rawPrice is num
        ? rawPrice.toDouble()
        : double.tryParse(rawPrice?.toString() ?? '0') ?? 0.0;
    final rawStock = product['stock'];
    final stock = rawStock is int
        ? rawStock
        : int.tryParse(rawStock?.toString() ?? '0') ?? 0;
    final isLowStock = stock < 50;
    final imageUrl = product['imageUrl']?.toString() ?? '';

    return Card(
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              Image.network(
                imageUrl,
                height: 98,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) => Container(
                  height: 98,
                  width: double.infinity,
                  color: Colors.deepPurple.withValues(alpha: 0.08),
                  child: const Icon(
                    Icons.image_not_supported,
                    size: 38,
                    color: Colors.deepPurple,
                  ),
                ),
              ),
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isLowStock
                        ? Colors.orange.shade700
                        : Colors.green.shade700,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isLowStock ? 'Poco stock ($stock)' : 'Stock: $stock',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.purple.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      categoryName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        color: Colors.purple,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '\$${price.toStringAsFixed(2)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: Colors.deepPurple.shade700,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => _showProductFormDialog(product: product),
                        borderRadius: BorderRadius.circular(16),
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: Colors.deepPurple,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => _deleteProduct(productId, name),
                        borderRadius: BorderRadius.circular(16),
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: Colors.redAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
          appBar: AppBar(
      title: const Text('Catálogo Spring Boot'),
      actions: [
        IconButton(
          tooltip: 'Recargar',
          icon: const Icon(Icons.refresh),
          onPressed: _reloadProducts,
        ),
        IconButton(
          tooltip: 'Configuración y Gafete',
          icon: const Icon(Icons.badge_outlined),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            );
          },
        ),
        IconButton(
          tooltip: 'Cerrar sesión',
          icon: const Icon(Icons.logout),
          onPressed: _signOut,
        ),
      ],
    ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showProductFormDialog(),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Nuevo'),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.deepPurple.withValues(alpha: 0.06),
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _searchCtrl,
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value.trim().toLowerCase();
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Buscar producto por nombre...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() {
                                _searchQuery = '';
                              });
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'GET $baseUrl$_activeEndpoint',
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.deepPurple,
                  ),
                ),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _endpoints.map((ep) {
                      final isSelected = _activeEndpoint == ep['path'];
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(ep['label']!),
                          selected: isSelected,
                          onSelected: (_) {
                            setState(() {
                              _activeEndpoint = ep['path']!;
                              _productsFuture = fetchProducts();
                            });
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<dynamic>>(
              future: _productsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return _buildErrorView(snapshot.error);
                }

                final allProducts = snapshot.data ?? [];
                final filteredProducts = allProducts.where((item) {
                  if (_searchQuery.isEmpty) return true;
                  final name = item['name']?.toString().toLowerCase() ?? '';
                  final category = item['category'] != null
                      ? item['category']['category'].toString().toLowerCase()
                      : '';
                  return name.contains(_searchQuery) ||
                      category.contains(_searchQuery);
                }).toList();

                if (filteredProducts.isEmpty) {
                  return const Center(
                    child: Text('No se encontraron productos'),
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.74,
                  ),
                  itemCount: filteredProducts.length,
                  itemBuilder: (context, index) {
                    final product =
                        Map<String, dynamic>.from(filteredProducts[index]);
                    return _buildProductCard(product);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
