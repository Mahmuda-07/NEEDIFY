import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'product_details.dart';

class CategoryPage extends StatefulWidget {
  final String category;
  const CategoryPage({super.key, required this.category});

  @override
  State<CategoryPage> createState() => _CategoryPageState();
}

class _CategoryPageState extends State<CategoryPage> {
  final supabase = Supabase.instance.client;
  String searchQuery = '';

  Future<List<Map<String, dynamic>>> fetchCategoryProducts() async {
    try {
      final data =
          await supabase
                  .from('products')
                  .select()
                  .eq('category', widget.category)
                  .order('created_at', ascending: false)
              as List<dynamic>;

      return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (e) {
      print('Error fetching products: $e');
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.category)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: InputDecoration(
                hintText: "Search ${widget.category}...",

                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: (value) {
                setState(() {
                  searchQuery = value.toLowerCase().trim();
                });
              },
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: fetchCategoryProducts(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final query = searchQuery;

                final filteredProducts = snapshot.data!.where((product) {
                  final name = (product['name'] ?? '')
                      .toString()
                      .toLowerCase()
                      .trim();
                  final sub = (product['subcategory'] ?? '')
                      .toString()
                      .toLowerCase()
                      .trim();

                  if (query.isEmpty) return true;

                  if (sub.isNotEmpty && query == sub) return true;

                  if (name.contains(query)) return true;

                  return false;
                }).toList();

                if (filteredProducts.isEmpty) {
                  return const Center(child: Text("No products found"));
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.8,
                  ),
                  itemCount: filteredProducts.length,
                  itemBuilder: (context, index) {
                    final product = filteredProducts[index];
                    return productCard(product);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget productCard(Map<String, dynamic> product) {
    return InkWell(
      onTap: () {
        
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailsPage(product: product),
          ),
        );
      },
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 3,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            children: [
              Expanded(
                child: (product['image'] != null && product['image'] != '')
                    ? Image.network(
                        product['image'],
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) {
                          return Image.asset(
                            'assets/images/default.png',
                            fit: BoxFit.cover,
                          );
                        },
                      )
                    : Image.asset(
                        'assets/images/default.png',
                        fit: BoxFit.cover,
                      ),
              ),
              const SizedBox(height: 8),
              Text(
                product['name'] ?? 'No name',
                style: const TextStyle(fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 5),
              Text(
                '${product['price'] ?? '0'} BDT',
                style: const TextStyle(color: Colors.blueAccent),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
