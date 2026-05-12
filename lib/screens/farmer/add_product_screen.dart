// ============================================================
// FILE: add_product_screen.dart
// PURPOSE: A form screen where a farmer fills in product details
//          (name, price, quantity, image, category, etc.) and
//          submits them to Firestore to list a new product.
// ============================================================

// dart:io provides the File class, used to work with local image files
import 'dart:io';

import 'package:flutter/material.dart';

// Firestore — used to save the new product document to the database
import 'package:cloud_firestore/cloud_firestore.dart';

// Firebase Auth — used to get the current farmer's uid to attach
// to the product so we know which farmer owns it
import 'package:firebase_auth/firebase_auth.dart';

// image_picker — a Flutter plugin to open the device gallery
// and let the user select a photo
import 'package:image_picker/image_picker.dart';

// path_provider — gives us a safe permanent folder on the device
// where we can copy and store the selected image
import 'package:path_provider/path_provider.dart';

// App-wide color constants
import '../../app_theme.dart';

// ============================================================
// MAIN CLASS: AddProductScreen
// TYPE: StatefulWidget
// WHY StatefulWidget? Because the screen has LOCAL state that
// changes over time:
//   - imageFile: changes when user picks a photo
//   - _isLoading: changes when form is being submitted
//   - _selectedCategory: changes when user picks a category
// We need setState() to rebuild the UI when these change.
// ============================================================
class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key});

  @override
  // createState() links this widget to its mutable state class
  State<AddProductScreen> createState() => _AddProductScreenState();
}

// ============================================================
// STATE CLASS: _AddProductScreenState
// This class holds all the mutable data and the logic for the form.
// ============================================================
class _AddProductScreenState extends State<AddProductScreen> {
  // ── TEXT FIELD CONTROLLERS ──────────────────────────────────
  // Each TextEditingController is linked to one TextField.
  // We call .text on them later to read what the farmer typed.
  // Fields marked * are required; others are optional.
  final nameController = TextEditingController(); // Product Name *
  final priceController = TextEditingController(); // Price (₹) *
  final quantityController = TextEditingController(); // Quantity *
  final locationController = TextEditingController(); // City / Location
  final phoneController = TextEditingController(); // Phone Number
  final descController = TextEditingController(); // Description

  // ── IMAGE STATE ─────────────────────────────────────────────
  // Holds the selected image file. Starts as null (no image selected).
  // When a photo is picked, this is updated via setState() which
  // triggers the UI to show the image instead of the placeholder.
  File? imageFile;

  // ImagePicker instance — used in pickImage() to open the gallery
  final picker = ImagePicker();

  // ── LOADING STATE ────────────────────────────────────────────
  // Controls whether the submit button shows a spinner or normal text.
  // Set to true during the Firebase save operation, false when done.
  bool _isLoading = false;

  // ── CATEGORY DROPDOWN STATE ──────────────────────────────────
  // Holds the currently selected category from the dropdown.
  // Starts as null — the dropdown will show no selection initially.
  String? _selectedCategory;

  // The fixed list of available product categories shown in the dropdown
  final List<String> _categories = [
    'Vegetables',
    'Fruits',
    'Grains',
    'Dairy',
    'Herbs',
    'Other'
  ];

  // ============================================================
  // METHOD: pickImage()
  // PURPOSE: Opens the device gallery and lets the farmer pick
  //          a photo for their product. The image is then copied
  //          to the app's documents folder for permanent storage.
  // WHY copy to documents folder? The gallery returns a temp path.
  //   Temp files can be deleted by the OS. Copying to the app's
  //   documents directory ensures the image persists permanently.
  // ============================================================
  Future<void> pickImage() async {
    // Open the gallery with 80% quality to reduce file size
    // source: ImageSource.gallery means gallery (not camera)
    final picked =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);

    // Only proceed if the user actually selected an image (not cancelled)
    if (picked != null) {
      // Get the app's permanent documents directory path
      final directory = await getApplicationDocumentsDirectory();

      // Build a unique file path using current timestamp
      // This prevents overwriting older images
      final newPath =
          '${directory.path}/${DateTime.now().millisecondsSinceEpoch}.jpg';

      // Copy the image from the temp path to our permanent path
      final newImage = await File(picked.path).copy(newPath);

      // Call setState() to update imageFile and trigger UI rebuild
      // The image picker area will now show the selected photo
      setState(() => imageFile = newImage);
    }
  }

  // ============================================================
  // METHOD: addProduct()
  // PURPOSE: Validates the form, saves the new product to Firestore,
  //          shows a success message, and goes back to the dashboard.
  // FLOW:
  //   1. Validate required fields
  //   2. Set loading state (show spinner)
  //   3. Get current user
  //   4. Save document to Firestore 'products' collection
  //   5. Show success snackbar
  //   6. Navigate back
  //   7. Reset loading state (in finally block — always runs)
  // ============================================================
  Future<void> addProduct() async {
    // ── STEP 1: VALIDATION ──────────────────────────────────────
    // Check that the three required fields are not empty.
    // If any are empty, show an error and stop here (return early).
    if (nameController.text.isEmpty ||
        priceController.text.isEmpty ||
        quantityController.text.isEmpty) {
      _showSnack('Please fill name, price and quantity');
      return; // Exit the method early — do not proceed to save
    }

    // ── STEP 2: START LOADING ────────────────────────────────────
    // Show the loading spinner on the submit button
    setState(() => _isLoading = true);

    try {
      // ── STEP 3: GET CURRENT USER ──────────────────────────────
      // FirebaseAuth gives us the logged-in farmer's uid
      // We store this as farmerId in the product document so we can
      // later query all products belonging to this farmer
      User? user = FirebaseAuth.instance.currentUser;

      // ── STEP 4: SAVE TO FIRESTORE ─────────────────────────────
      // .collection("products") selects the products collection.
      // .add() creates a new document with an auto-generated ID
      // and the map of field values below.
      await FirebaseFirestore.instance.collection("products").add({
        // .trim() removes any leading/trailing whitespace the user typed
        "name": nameController.text.trim(),
        "price": priceController.text.trim(),
        "quantity": quantityController.text.trim(),
        "location": locationController.text.trim(),
        "phone": phoneController.text.trim(),
        "description": descController.text.trim(),

        // Use selected category, or default to 'Other' if none selected
        "category": _selectedCategory ?? 'Other',

        // Store the local file path of the image.
        // If no image was picked, store an empty string.
        // NOTE: This stores a device-local path, not a URL.
        "image": imageFile?.path ?? "",

        // The farmer's Firebase UID — used to filter products by farmer
        "farmerId": user!.uid,

        // Server-side timestamp so we know when the product was listed
        "createdAt": Timestamp.now(),

        // Initialize rating fields to zero — buyers can rate later
        "avgRating": 0.0,
        "ratingCount": 0,
      });

      // ── STEP 5: CHECK MOUNTED ─────────────────────────────────
      // After an async operation (await), the widget might have been
      // removed from the widget tree (e.g. user pressed back).
      // Calling setState() or accessing context on a disposed widget
      // causes a runtime error. This check prevents that.
      if (!mounted) return;

      // ── STEP 6: SHOW SUCCESS MESSAGE ──────────────────────────
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Product added successfully!')),
      );

      // ── STEP 7: GO BACK TO DASHBOARD ─────────────────────────
      // Navigator.pop() removes this screen and returns to FarmerDashboard.
      // The dashboard's StreamBuilder will automatically show the new product.
      Navigator.pop(context);
    } catch (e) {
      // If anything in the try block throws an error (network issue,
      // Firestore permission error, etc.), catch it and show an error message.
      _showSnack('Failed to add product. Try again.');
    } finally {
      // finally ALWAYS runs — whether try succeeded or catch ran.
      // This guarantees _isLoading is always reset to false,
      // so the button is never permanently stuck as a spinner.
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ============================================================
  // METHOD: _showSnack()
  // PURPOSE: A small helper method to show a SnackBar message.
  // Keeps the code DRY — used in multiple places above instead
  // of repeating the ScaffoldMessenger.of(context)... code.
  // ============================================================
  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // ============================================================
  // BUILD METHOD: Defines the visual UI of this screen
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Add Product')),

      // SingleChildScrollView allows the form to scroll vertically,
      // important because the form is longer than most phone screens
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── WIDGET 1: IMAGE PICKER AREA ──────────────────────
            // A tappable container that either shows the selected
            // image or a placeholder prompt
            GestureDetector(
              onTap: pickImage, // Calls pickImage() when tapped
              child: Container(
                width: double.infinity,
                height: 180,
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  // Border changes appearance based on whether image is selected:
                  // — No image: thin grey dashed-style border
                  // — Image picked: thicker green (primary) border
                  border: Border.all(
                    color: imageFile != null
                        ? AppTheme.primary // Green if image selected
                        : const Color(0xFFE2E8F0), // Light grey if not
                    width: imageFile != null ? 2 : 1.5,
                  ),
                ),
                // Conditional rendering:
                // If imageFile is set → show the actual image
                // If not → show placeholder icon and text
                child: imageFile != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        // Image.file() renders a local file as an image widget
                        child: Image.file(imageFile!, fit: BoxFit.cover),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Camera/photo icon with 60% opacity (semi-faded)
                          Icon(Icons.add_photo_alternate_outlined,
                              size: 48,
                              color: AppTheme.primary.withOpacity(0.6)),
                          const SizedBox(height: 10),
                          const Text(
                            'Tap to add product photo',
                            style: TextStyle(
                                color: AppTheme.textLight,
                                fontFamily: 'Poppins',
                                fontSize: 14),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 24),

            // ── SECTION LABEL: Product Details ───────────────────
            // _SectionLabel is a simple helper widget (defined below)
            // that renders a small green bold section heading
            _SectionLabel('Product Details'),
            const SizedBox(height: 12),

            // ── WIDGET 2: Product Name TextField ─────────────────
            // Required field — marked with * in the label
            // prefixIcon shows a small icon inside the text field on the left
            TextField(
              controller: nameController, // Linked to nameController
              decoration: const InputDecoration(
                labelText: 'Product Name *',
                prefixIcon: Icon(Icons.eco_outlined, color: AppTheme.primary),
              ),
            ),
            const SizedBox(height: 14),

            // ── WIDGET 3: Description TextField ──────────────────
            // Optional — maxLines: 2 allows 2 lines of input
            TextField(
              controller: descController,
              maxLines: 2, // Expands to 2 lines height
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                prefixIcon: Icon(Icons.notes_outlined, color: AppTheme.primary),
              ),
            ),
            const SizedBox(height: 14),

            // ── WIDGET 4: Category Dropdown ───────────────────────
            // DropdownButtonFormField shows a selectable dropdown list.
            // value: currently selected item
            // items: the list of options to show
            // onChanged: called when user picks a new option
            DropdownButtonFormField<String>(
              value: _selectedCategory, // Reflects current selection in UI
              decoration: InputDecoration(
                labelText: 'Category',
                prefixIcon: const Icon(Icons.category_outlined,
                    color: AppTheme.primary),
                // Custom border styling for all 3 states:
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                enabledBorder: OutlineInputBorder(
                    // Normal (not focused)
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                focusedBorder: OutlineInputBorder(
                    // When tapped/active
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        const BorderSide(color: AppTheme.primary, width: 2)),
                filled: true,
                fillColor: Colors.white,
              ),
              // Map the _categories list to dropdown menu items
              // Each item shows the category name as text
              items: _categories
                  .map((c) => DropdownMenuItem(
                      value: c,
                      child: Text(c,
                          style: const TextStyle(fontFamily: 'Poppins'))))
                  .toList(),
              // When user selects an option, update _selectedCategory
              // setState() triggers a rebuild so the UI shows the selection
              onChanged: (val) => setState(() => _selectedCategory = val),
            ),
            const SizedBox(height: 24),

            // ── SECTION LABEL: Pricing & Stock ───────────────────
            _SectionLabel('Pricing & Stock'),
            const SizedBox(height: 12),

            // ── WIDGET 5: Price & Quantity in one Row ─────────────
            // Expanded inside Row = each field takes half the row width
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: priceController,
                    // Opens numeric keyboard on mobile for price input
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Price (₹) *',
                      prefixIcon:
                          Icon(Icons.currency_rupee, color: AppTheme.primary),
                    ),
                  ),
                ),
                const SizedBox(width: 12), // Gap between the two fields
                Expanded(
                  child: TextField(
                    controller: quantityController,
                    decoration: const InputDecoration(
                      labelText: 'Quantity *',
                      prefixIcon:
                          Icon(Icons.scale_outlined, color: AppTheme.primary),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // ── SECTION LABEL: Contact & Location ────────────────
            _SectionLabel('Contact & Location'),
            const SizedBox(height: 12),

            // ── WIDGET 6: Location TextField ──────────────────────
            TextField(
              controller: locationController,
              decoration: const InputDecoration(
                labelText: 'City / Location',
                prefixIcon:
                    Icon(Icons.location_on_outlined, color: AppTheme.primary),
              ),
            ),
            const SizedBox(height: 14),

            // ── WIDGET 7: Phone Number TextField ──────────────────
            // keyboardType: TextInputType.phone opens the phone dial pad
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone Number',
                prefixIcon: Icon(Icons.phone_outlined, color: AppTheme.primary),
              ),
            ),
            const SizedBox(height: 32),

            // ── WIDGET 8: SUBMIT BUTTON ───────────────────────────
            // SizedBox with full width makes the button stretch edge to edge
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                // When _isLoading is true, pass null to disable the button
                // (ElevatedButton is automatically disabled when onPressed is null)
                onPressed: _isLoading ? null : addProduct,

                // Toggle button content based on loading state:
                // Loading → circular spinner
                // Not loading → "Add Product 🌾" text
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        // CircularProgressIndicator shows an animated spinner
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Text('Add Product 🌾'),
              ),
            ),
            const SizedBox(height: 20), // Bottom padding to avoid FAB overlap
          ],
        ),
      ),
    );
  }
}

// ============================================================
// HELPER WIDGET: _SectionLabel
// PURPOSE: Renders a small green bold section heading inside
//          the form to visually separate form sections.
//          e.g. "PRODUCT DETAILS", "PRICING & STOCK"
// TYPE: StatelessWidget — purely presentational, no logic.
// ============================================================
class _SectionLabel extends StatelessWidget {
  final String text; // The label text to display
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700, // Bold
        color: AppTheme.primary, // Green color
        fontFamily: 'Poppins',
        letterSpacing: 0.5, // Slight spacing between letters
      ),
    );
  }
}
