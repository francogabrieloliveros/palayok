import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cmsc23/providers/item_provider.dart';
import 'package:cmsc23/models/item_model.dart';

final _cloudinaryCloudName = dotenv.env['CLOUDINARY_CLOUD_NAME'] ?? '';
final _cloudinaryUploadPreset = dotenv.env['CLOUDINARY_UPLOAD_PRESET'] ?? '';

class EditPostScreen extends StatefulWidget {
  final ItemModel item;
  const EditPostScreen({super.key, required this.item});

  @override
  State<EditPostScreen> createState() => _EditPostScreenState();
}

class _EditPostScreenState extends State<EditPostScreen> {
  final _productNameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationAddressController = TextEditingController();

  File? _pickedImage;
  bool _isUploadingImage = false;
  String? _uploadedImageUrl;

  DateTime? _expirationDate;
  bool _isSubmitting = false;

  final MapController _mapController = MapController();
  LatLng _pickedLocation = const LatLng(14.5995, 120.9842);
  bool _isLoadingLocation = true;

  final List<String> _allTags = [
    'Plant-based',
    'Keto Friendly',
    'Paleo',
    'Dairy-free',
    'Pescatarian',
    'Nut-free',
    'Raw Food',
    'Halal',
    'Kosher',
  ];

  final List<String> _selectedTags = [];

  @override
  void initState() {
    super.initState();
    _productNameController.text = widget.item.productName;
    _descriptionController.text = widget.item.description;
    _locationAddressController.text = widget.item.locationAddress;
    _expirationDate = widget.item.expirationDate;
    _uploadedImageUrl = widget.item.imageUrl;
    _pickedLocation = LatLng(widget.item.latitude, widget.item.longitude);
    _selectedTags.addAll(widget.item.tags);
    _determinePosition();
  }

  @override
  void dispose() {
    _productNameController.dispose();
    _descriptionController.dispose();
    _locationAddressController.dispose();
    super.dispose();
  }

  Future<void> _determinePosition() async {
    setState(() => _isLoadingLocation = true);

    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) setState(() => _isLoadingLocation = false);
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        if (mounted) setState(() => _isLoadingLocation = false);
        return;
      }
    }
    if (permission == LocationPermission.deniedForever) {
      if (mounted) setState(() => _isLoadingLocation = false);
      return;
    }

    try {
      final position = await Geolocator.getCurrentPosition();
      if (mounted) {
        setState(() {
          _pickedLocation = LatLng(position.latitude, position.longitude);
          _isLoadingLocation = false;
        });
        _mapController.move(_pickedLocation, 15.0);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingLocation = false);
    }
  }

  Future<void> _pickAndUploadImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 20,
    );
    if (picked == null) return;

    setState(() {
      _pickedImage = File(picked.path);
      _isUploadingImage = true;
      _uploadedImageUrl = null;
    });

    try {
      final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/$_cloudinaryCloudName/image/upload',
      );
      final request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = _cloudinaryUploadPreset
        ..files.add(await http.MultipartFile.fromPath('file', picked.path));

      final response = await request.send();
      final body = await response.stream.bytesToString();
      final json = jsonDecode(body) as Map<String, dynamic>;

      if (response.statusCode == 200) {
        setState(() => _uploadedImageUrl = json['secure_url'] as String);
      } else {
        _showSnack(
          'Image upload failed: ${json['error']?['message'] ?? 'Unknown error'}',
        );
        setState(() => _pickedImage = null);
      }
    } catch (e) {
      _showSnack('Image upload error: $e');
      setState(() => _pickedImage = null);
    } finally {
      setState(() => _isUploadingImage = false);
    }
  }

  void _toggleTag(String tag) {
    setState(() {
      _selectedTags.contains(tag)
          ? _selectedTags.remove(tag)
          : _selectedTags.add(tag);
    });
  }

  Future<void> _pickExpirationDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: Color(0xFF0C5C2E),
            onPrimary: Colors.white,
            surface: Color(0xFFF8F9FA),
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _expirationDate = picked);
  }

  Future<void> _submit() async {
    final productName = _productNameController.text.trim();
    final description = _descriptionController.text.trim();
    final locationAddress = _locationAddressController.text.trim();

    if (productName.isEmpty) {
      _showSnack('Please enter a product name');
      return;
    }
    if (description.isEmpty) {
      _showSnack('Please enter a description');
      return;
    }
    if (_uploadedImageUrl == null) {
      _showSnack('Please upload a photo');
      return;
    }
    if (_expirationDate == null) {
      _showSnack('Please set an expiration date');
      return;
    }
    if (locationAddress.isEmpty) {
      _showSnack('Please enter a pickup address');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final error = await context
          .read<ItemProvider>()
          .updateItem(widget.item.id, {
            'productName': productName,
            'description': description,
            'imageUrl': _uploadedImageUrl!,
            'expirationDate': _expirationDate!.toIso8601String(),
            'locationAddress': locationAddress,
            'latitude': _pickedLocation.latitude,
            'longitude': _pickedLocation.longitude,
            'tags': _selectedTags,
          });

      if (!mounted) return;
      if (error != null) {
        _showSnack('Failed to edit post: $error');
      } else {
        _showSnack('Post edited successfully!');
        Navigator.pop(context);
      }
    } catch (e) {
      _showSnack('Failed to edit post: $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _buildLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: Colors.black54,
        letterSpacing: 1,
      ),
    ),
  );

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData prefixIcon,
    int maxLines = 1,
  }) => TextField(
    controller: controller,
    maxLines: maxLines,
    style: const TextStyle(fontSize: 14),
    decoration: InputDecoration(
      prefixIcon: Icon(prefixIcon, color: const Color(0xFF0C5C2E), size: 20),
      hintText: hintText,
      hintStyle: const TextStyle(color: Colors.black38),
      filled: true,
      fillColor: Colors.grey[200],
      contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color(0xFFF8F9FA),
        title: Text("Edit your food"),
      ),
      backgroundColor: const Color(0xFFF8F9FA),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildLabel('FOOD PHOTO'),
              GestureDetector(
                onTap: _isUploadingImage ? null : _pickAndUploadImage,
                child: Container(
                  height: 180,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    image: _pickedImage != null
                        ? DecorationImage(
                            image: FileImage(_pickedImage!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: _isUploadingImage
                      ? const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircularProgressIndicator(
                                color: Color(0xFF0C5C2E),
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Uploading…',
                                style: TextStyle(color: Colors.black54),
                              ),
                            ],
                          ),
                        )
                      : _pickedImage == null
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.add_photo_alternate_outlined,
                              size: 44,
                              color: Color(0xFF0C5C2E),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Tap to add a photo',
                              style: TextStyle(
                                color: Colors.black45,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 24),

              _buildLabel('FOOD NAME'),
              _buildTextField(
                controller: _productNameController,
                hintText: 'e.g. Homemade Adobo',
                prefixIcon: Icons.fastfood_outlined,
              ),
              const SizedBox(height: 20),

              _buildLabel('DESCRIPTION'),
              _buildTextField(
                controller: _descriptionController,
                hintText: 'Describe your food, portions, pickup instructions…',
                prefixIcon: Icons.notes_outlined,
                maxLines: 4,
              ),
              const SizedBox(height: 20),

              _buildLabel('EXPIRATION DATE'),
              GestureDetector(
                onTap: _pickExpirationDate,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        color: Color(0xFF0C5C2E),
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _expirationDate == null
                            ? 'Select expiration date'
                            : '${_expirationDate!.year}-'
                                  '${_expirationDate!.month.toString().padLeft(2, '0')}-'
                                  '${_expirationDate!.day.toString().padLeft(2, '0')}',
                        style: TextStyle(
                          fontSize: 14,
                          color: _expirationDate == null
                              ? Colors.black38
                              : Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              _buildLabel('PICKUP LOCATION'),
              Container(
                height: 220,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    children: [
                      FlutterMap(
                        mapController: _mapController,
                        options: MapOptions(
                          initialCenter: _pickedLocation,
                          initialZoom: 14.25,
                          onPositionChanged: (position, hasGesture) {
                            if (hasGesture) {
                              setState(() {
                                _pickedLocation = position.center;
                              });
                            }
                          },
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.cmsc23.elbites',
                          ),
                        ],
                      ),
                      // Fixed center pin
                      _isLoadingLocation
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: Color(0xFF0C5C2E),
                              ),
                            )
                          : const Center(
                              child: Icon(
                                Icons.location_on,
                                color: Color(0xFF0C5C2E),
                                size: 44,
                              ),
                            ),
                      // Recenter button
                      Positioned(
                        bottom: 12,
                        right: 12,
                        child: FloatingActionButton.small(
                          backgroundColor: Colors.white,
                          onPressed: _determinePosition,
                          child: const Icon(
                            Icons.my_location,
                            color: Color(0xFF0C5C2E),
                          ),
                        ),
                      ),
                      // Coordinates badge
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              _buildTextField(
                controller: _locationAddressController,
                hintText: 'e.g. Blk 3 Lot 5, Mabini St, Los Baños',
                prefixIcon: Icons.home_outlined,
              ),
              const SizedBox(height: 24),

              _buildLabel('TAGS'),
              Wrap(
                spacing: 10,
                runSpacing: 12,
                children: _allTags.map((tag) {
                  final isSelected = _selectedTags.contains(tag);
                  return GestureDetector(
                    onTap: () => _toggleTag(tag),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFFC0F4CD)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: isSelected
                            ? Border.all(
                                color: const Color(
                                  0xFF0C5C2E,
                                ).withValues(alpha: 0.5),
                              )
                            : Border.all(color: Colors.grey.shade300),
                      ),
                      child: Text(
                        tag,
                        style: TextStyle(
                          fontSize: 13,
                          color: isSelected
                              ? const Color(0xFF0C5C2E)
                              : Colors.black54,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 32),

              ElevatedButton(
                onPressed: (_isSubmitting || _isUploadingImage)
                    ? null
                    : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0C5C2E),
                  disabledBackgroundColor: Colors.grey[300],
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Edit Food',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),

              const SizedBox(height: 12),

              ElevatedButton(
                onPressed: _isSubmitting
                    ? null
                    : () async {
                        final itemProvider = context.read<ItemProvider>();
                        final navigator = Navigator.of(context);
                        final messenger = ScaffoldMessenger.of(context);

                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Delete post'),
                            content: const Text(
                              'Are you sure you want to delete this post? This cannot be undone.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(context, true),
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.red,
                                ),
                                child: const Text('Delete'),
                              ),
                            ],
                          ),
                        );

                        if (confirm != true) return;
                        if (!mounted) return;

                        setState(() => _isSubmitting = true);

                        final error = await itemProvider.deleteItem(
                          widget.item.id,
                        );

                        if (!mounted) return;

                        setState(() => _isSubmitting = false);
                        if (error != null) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text('Failed to delete post: $error'),
                            ),
                          );
                        } else {
                          navigator.pop();
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFC0392B),
                  disabledBackgroundColor: Colors.grey[300],
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Delete Post',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
