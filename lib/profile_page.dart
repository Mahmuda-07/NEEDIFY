import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'donation_form.dart';
import 'home_page.dart';
import 'notifications_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final supabase = Supabase.instance.client;
  late String userId;

  @override
  void initState() {
    super.initState();
    final user = supabase.auth.currentUser;
    if (user != null) userId = user.id;
  }

  @override
  Widget build(BuildContext context) {
    final user = supabase.auth.currentUser;
    if (user == null) {
      Future.microtask(() {
        Navigator.pushReplacementNamed(context, '/');
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("My Donations"),
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const HomePage()),
            );
          },
        ),
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_none, size: 28),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const NotificationsPage(),
                    ),
                  );
                },
              ),
              FutureBuilder<int>(
                future: fetchPendingRequests(),
                builder: (context, snapshot) {
                  int count = snapshot.data ?? 0;
                  if (count == 0) return const SizedBox();
                  return Positioned(
                    right: 10,
                    top: 10,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$count',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),

          TextButton(
            onPressed: () async {
              await supabase.auth.signOut();
              Navigator.pushReplacementNamed(context, '/');
            },
            child: const Text(
              "Logout",
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: fetchUserProducts(userId),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.data!.isEmpty) {
            return const Center(child: Text("No donations yet."));
          }

          return ListView(
            children: snapshot.data!.map((data) {
              return Card(
                 color: Colors.grey.shade200,
                margin: const EdgeInsets.all(10),
                child: ListTile(
                  leading: data['image'] != null && data['image'] != ''
                      ? Image.network(
                          data['image'],
                          width: 90,
                          height: 90,
                          fit: BoxFit.cover,
                        )
                      : const Icon(Icons.image, size: 90),
                  title: Text(
                    data['name'] ?? 'No Name',
                    style: const TextStyle(
                      color: Colors.teal,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      RichText(
                        text: TextSpan(
                          children: [
                            const TextSpan(
                              text: "Price: ",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                            ),
                            TextSpan(
                              text: "${data['price']}",
                              style: const TextStyle(color: Colors.black),
                            ),
                          ],
                        ),
                      ),
                      RichText(
                        text: TextSpan(
                          children: [
                            const TextSpan(
                              text: "Location: ",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                            ),
                            TextSpan(
                              text: "${data['location']}",
                              style: const TextStyle(color: Colors.black),
                            ),
                          ],
                        ),
                      ),
                      RichText(
                        text: TextSpan(
                          children: [
                            const TextSpan(
                              text: "Phone: ",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                            ),
                            TextSpan(
                              text: "${data['phone']}",
                              style: const TextStyle(color: Colors.black),
                            ),
                          ],
                        ),
                      ),
                      if (data['description'] != null &&
                          data['description']!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4.0),
                          child: RichText(
                            text: TextSpan(
                              children: [
                                const TextSpan(
                                  text: "Description: ",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                                TextSpan(
                                  text: "${data['description']}",
                                  style: const TextStyle(color: Colors.black),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.deepPurpleAccent),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => DonationForm(
                                existingDocId: data['id'],
                                existingData: data,
                              ),
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text("Confirm Delete"),
                              content: const Text(
                                "Are you sure you want to delete this donation?",
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text("No"),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text("Yes"),
                                ),
                              ],
                            ),
                          );

                          if (confirm != true) return;

                          try {
                            final imageUrl = data['image'] ?? '';
                            await supabase
                                .from('transactions')
                                .delete()
                                .eq('product_id', data['id']);
                            await supabase
                                .from('products')
                                .delete()
                                .eq('id', data['id']);

                            if (imageUrl.isNotEmpty) {
                              try {
                                final uri = Uri.parse(imageUrl);
                                final segments = uri.pathSegments;
                                final bucketIndex = segments.indexOf(
                                  'products',
                                );
                                if (bucketIndex != -1 &&
                                    bucketIndex + 1 < segments.length) {
                                  final filePath = segments
                                      .sublist(bucketIndex + 1)
                                      .join('/');
                                  await supabase.storage
                                      .from('products')
                                      .remove([filePath]);
                                }
                              } catch (e) {
                                print("Failed to delete image: $e");
                              }
                            }
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Donation deleted successfully"),
                              ),
                            );
                            if (mounted) setState(() {});
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text("Error deleting: $e")),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }
  Future<List<Map<String, dynamic>>> fetchUserProducts(String userId) async {
    final List<dynamic> response = await supabase
        .from('products')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    return response.map((e) => Map<String, dynamic>.from(e)).toList();
  }
  Future<int> fetchPendingRequests() async {
    final user = supabase.auth.currentUser;
    if (user == null) return 0;

    final data = await supabase
        .from('transactions')
        .select()
        .eq('donor_id', user.id)
        .eq('status', 'pending');

    return (data as List).length;
  }
}
