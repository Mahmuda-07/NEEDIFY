import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mime/mime.dart';
import 'profile_page.dart';

class DonationForm extends StatefulWidget {
  final String? existingDocId;
  final Map<String, dynamic>? existingData;

  const DonationForm({super.key, this.existingDocId, this.existingData});

  @override
  State<DonationForm> createState() => _DonationFormState();
}

class _DonationFormState extends State<DonationForm> {
  final supabase = Supabase.instance.client;
  final _formKey = GlobalKey<FormState>();

  final TextEditingController nameController = TextEditingController();
  final TextEditingController priceController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController locationController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();

  String? selectedCategory;
  String? selectedSubCategory;

  File? imageFile;
  final picker = ImagePicker();

  final Map<String, List<String>> subCategories = {
    'Food': ['Baby Food', 'Cooked Food', 'Packed Food'],
    'Clothes': ['Men', 'Women', 'Kids'],
    'Medicine': [],
  };

  @override
  void initState() {
    super.initState();
    if (widget.existingData != null) {
      final data = widget.existingData!;
      nameController.text = data['name'] ?? '';
      priceController.text = data['price'] ?? '';
      phoneController.text = data['phone'] ?? '';
      locationController.text = data['location'] ?? '';
      descriptionController.text = data['description'] ?? '';
      selectedCategory = data['category'];
      selectedSubCategory = data['subcategory'];
    }
  }

  Future pickImage(ImageSource source) async {
    final pickedFile = await picker.pickImage(source: source);
    if (pickedFile != null) {
      setState(() {
        imageFile = File(pickedFile.path);
      });
    }
  }

  Future<String?> uploadImage(File file) async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return null;

      final fileName = DateTime.now().millisecondsSinceEpoch.toString();
      final extension = file.path.split('.').last;
      final bytes = await file.readAsBytes();
      final mimeType = lookupMimeType(file.path) ?? 'image/jpeg';

      await supabase.storage
          .from('products')
          .uploadBinary(
            'products/$fileName.$extension',
            bytes,
            fileOptions: FileOptions(contentType: mimeType, upsert: false),
          );

      return supabase.storage
          .from('products')
          .getPublicUrl('products/$fileName.$extension');
    } catch (e) {
      print('Upload error: $e');
      return null;
    }
  }

  Future<void> addOrUpdateProduct() async {
    if (_formKey.currentState!.validate() && selectedCategory != null) {
      String? imageUrl = widget.existingData?['image'] ?? '';

      if (imageFile != null) {
        final uploadedUrl = await uploadImage(imageFile!);
        if (uploadedUrl != null) imageUrl = uploadedUrl;
      }

      final user = supabase.auth.currentUser;

      final data = {
        'name': nameController.text,
        'price': priceController.text,
        'phone': phoneController.text,
        'location': locationController.text,
        'description': descriptionController.text,
        'category': selectedCategory,
        'subcategory': selectedSubCategory ?? '',
        'image': imageUrl,
        'user_id': user?.id,
        'created_at': DateTime.now().toIso8601String(),
      };

      if (widget.existingDocId != null) {
        await supabase
            .from('products')
            .update(data)
            .eq('id', widget.existingDocId!);
      } else {
        await supabase.from('products').insert(data);
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Product saved!")));

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const ProfilePage()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existingDocId != null ? "Edit Donation" : "Donate Item",
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Card(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 8,
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: "Product Name",
                      ),
                      validator: (value) =>
                          value!.isEmpty ? "Enter product name" : null,
                    ),
                    TextFormField(
                      controller: priceController,
                      decoration: const InputDecoration(labelText: "Price"),
                      keyboardType: TextInputType.number,
                      validator: (value) =>
                          value!.isEmpty ? "Enter price" : null,
                    ),
                    TextFormField(
                      controller: phoneController,
                      decoration: const InputDecoration(labelText: "Phone"),
                      validator: (value) =>
                          value!.isEmpty ? "Enter phone number" : null,
                    ),
                    TextFormField(
                      controller: locationController,
                      decoration: const InputDecoration(labelText: "Location"),
                      validator: (value) =>
                          value!.isEmpty ? "Enter location" : null,
                    ),
                    TextFormField(
                      controller: descriptionController,
                      decoration: const InputDecoration(
                        labelText: "Description",
                      ),
                      maxLines: 3,
                    ),

                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: selectedCategory,
                      hint: const Text("Select Category"),
                      items: subCategories.keys
                          .map(
                            (cat) =>
                                DropdownMenuItem(value: cat, child: Text(cat)),
                          )
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          selectedCategory = value;
                          selectedSubCategory = null;
                        });
                      },
                      validator: (value) =>
                          value == null ? "Select a category" : null,
                    ),
                    if (selectedCategory != null &&
                        subCategories[selectedCategory]!.isNotEmpty)
                      DropdownButtonFormField<String>(
                        value: selectedSubCategory,
                        hint: const Text("Select Subcategory"),
                        items: subCategories[selectedCategory]!
                            .map(
                              (sub) => DropdownMenuItem(
                                value: sub,
                                child: Text(sub),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          setState(() {
                            selectedSubCategory = value;
                          });
                        },
                      ),
                    const SizedBox(height: 16),

                    GestureDetector(
                      onTap: () {
                        showModalBottomSheet(
                          context: context,
                          builder: (context) => SafeArea(
                            child: Wrap(
                              children: [
                                ListTile(
                                  leading: const Icon(Icons.photo_library),
                                  title: const Text("Choose from Gallery"),
                                  onTap: () {
                                    Navigator.pop(context);
                                    pickImage(ImageSource.gallery);
                                  },
                                ),
                                ListTile(
                                  leading: const Icon(Icons.camera_alt),
                                  title: const Text("Take a Photo"),
                                  onTap: () {
                                    Navigator.pop(context);
                                    pickImage(ImageSource.camera);
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                      child: Container(
                        height: 150,
                        width: double.infinity,
                        color: Colors.grey.shade200,
                        child: imageFile != null
                            ? Image.file(imageFile!, fit: BoxFit.cover)
                            : widget.existingData != null &&
                                  widget.existingData!['image'] != ''
                            ? Image.network(
                                widget.existingData!['image'],
                                fit: BoxFit.cover,
                              )
                            : const Icon(Icons.add_a_photo, size: 50),
                      ),
                    ),

                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,

                      child: ElevatedButton(
                        onPressed: addOrUpdateProduct,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepPurpleAccent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: Text(
                          widget.existingDocId != null ? "Update" : "Submit",
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
