import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProductDetailsPage extends StatelessWidget {
  final Map<String, dynamic> product;

  const ProductDetailsPage({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Product Details")),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Image
            if (product['image'] != null && product['image'] != '')
              Image.network(
                product['image'],
                width: double.infinity,
                fit: BoxFit.contain,
              )
            else
              Image.asset(
                'assets/images/default.png',
                width: double.infinity,
                fit: BoxFit.contain,
              ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product Info
                  Text(
                    product['name'] ?? '',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  RichText(
                    text: TextSpan(
                      children: [
                        const TextSpan(
                          text: "Price: ",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Colors.black,
                          ),
                        ),
                        TextSpan(
                          text: "${product['price'] ?? ''}",
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  RichText(
                    text: TextSpan(
                      children: [
                        const TextSpan(
                          text: "Location: ",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Colors.black,
                          ),
                        ),
                        TextSpan(
                          text: "${product['location'] ?? ''}",
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  RichText(
                    text: TextSpan(
                      children: [
                        const TextSpan(
                          text: "Phone: ",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Colors.black,
                          ),
                        ),
                        TextSpan(
                          text: "${product['phone'] ?? ''}",
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Description:",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    product['description'] ?? 'No description',
                    style: const TextStyle(fontSize: 14, color: Colors.white),
                  ),
                  const SizedBox(height: 20),

                  // ✅ Confirm / Sold Button
                  FutureBuilder<bool>(
                    future: isProductSold(product['id']),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final sold = snapshot.data!;
                      final supabase = Supabase.instance.client;
                      final currentUser = supabase.auth.currentUser;
                      final isDonor =
                          currentUser != null &&
                          currentUser.id == product['user_id'];

                      // 💡 If donor or sold, disable ordering
                      final isOrderDisabled = sold || isDonor;

                      return SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: isOrderDisabled
                              ? null
                              : () => showOrderDialog(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isOrderDisabled
                                ? Colors.grey
                                : Colors.deepPurpleAccent,
                            foregroundColor: Colors.white,
                          ),
                          child: Text(
                            sold
                                ? 'Not Available'
                                : isDonor
                                    ? 'You donated this item'
                                    : 'Confirm Order',
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ✅ Check if product is sold
  Future<bool> isProductSold(String productId) async {
    final supabase = Supabase.instance.client;

    final data = await supabase
        .from('transactions')
        .select()
        .eq('product_id', productId)
        .eq('status', 'approved')
        .limit(1);

    return data.isNotEmpty;
  }

  // ✅ Buyer Order Form Dialog (without buyer_id)
  Future<void> showOrderDialog(BuildContext context) async {
    final _formKey = GlobalKey<FormState>();
    final buyerNameController = TextEditingController();
    final buyerPhoneController = TextEditingController();
    final buyerLocationController = TextEditingController();
    String deliveryMethod = 'Cash on Delivery';

    final supabase = Supabase.instance.client;

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Order'),
        content: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: buyerNameController,
                decoration: const InputDecoration(labelText: 'Your Name'),
                validator: (v) => v!.isEmpty ? 'Enter name' : null,
              ),
              TextFormField(
                controller: buyerPhoneController,
                decoration: const InputDecoration(labelText: 'Phone'),
                validator: (v) => v!.isEmpty ? 'Enter phone' : null,
              ),
              TextFormField(
                controller: buyerLocationController,
                decoration: const InputDecoration(labelText: 'Location'),
                validator: (v) => v!.isEmpty ? 'Enter location' : null,
              ),
              DropdownButtonFormField<String>(
                value: deliveryMethod,
                items: const [
                  DropdownMenuItem(
                    value: 'Cash on Delivery',
                    child: Text('Cash on Delivery'),
                  ),
                  DropdownMenuItem(value: 'Other', child: Text('Other Method')),
                ],
                onChanged: (v) => deliveryMethod = v!,
                decoration: const InputDecoration(labelText: 'Delivery Method'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (_formKey.currentState!.validate()) {
                await supabase.from('transactions').insert({
                  'product_id': product['id'],
                  'donor_id': product['user_id'],
                  'buyer_name': buyerNameController.text,
                  'buyer_phone': buyerPhoneController.text,
                  'buyer_location': buyerLocationController.text,
                  'delivery_method': deliveryMethod,
                  'status': 'pending',
                  'created_at': DateTime.now().toIso8601String(),
                });
                Navigator.pop(context);
                // ✅ SnackBar with child last
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Order placed!'),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurpleAccent,
              foregroundColor: Colors.white,
            ),
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }
}

