import 'package:flutter/material.dart';

class ProductCard extends StatelessWidget {
  final String name;
  final String price;
  final String status;
  final String? imageUrl;
  final String? category;
  final VoidCallback onTap;
  final bool isStockAvailable; // Kept your new stock flag

  const ProductCard({
    super.key,
    required this.name,
    required this.price,
    required this.status,
    required this.onTap,
    this.imageUrl,
    this.category,
    this.isStockAvailable = true,
  });

  // Grayscale color matrix
  static const List<double> _grayscaleMatrix = <double>[
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ];

  @override
  Widget build(BuildContext context) {
    final isAvailable = (status.toLowerCase() == 'active' ||
        status.toLowerCase() == 'available');
    // A product is clickable only if it's active AND has stock
    final isClickable = isAvailable && isStockAvailable;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    // 1. Main Card Content (Unchanged internal layout)
    Widget cardContent = Stack(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Image Section
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: imageUrl != null && imageUrl!.isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Icon(
                              Icons.local_cafe,
                              size: 40,
                              color: Theme.of(context)
                                  .primaryColor
                                  .withOpacity(0.5),
                            );
                          },
                        ),
                      )
                    : Icon(
                        Icons.local_cafe,
                        size: 40,
                        color: Theme.of(context).primaryColor.withOpacity(0.5),
                      ),
              ),
              const SizedBox(width: 16),
              // Info Section
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    if (category != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: isDarkMode
                              ? Colors.grey.shade800
                              : Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          category!.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: isDarkMode
                                ? Colors.grey.shade300
                                : Colors.grey.shade700,
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      '₱$price',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // Overlays (Out of Stock / Unavailable)
        if (!isStockAvailable)
          _buildOverlay('Out of Stock', Colors.red)
        else if (!isAvailable)
          _buildOverlay('Unavailable', Colors.orange),
      ],
    );

    // 2. Build the Card
    Widget productCard = Card(
      elevation: isClickable ? 2 : 0, // Remove shadow if disabled
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: isDarkMode ? const Color(0xFF2D2D2D) : Colors.white,
      child: InkWell(
        onTap: isClickable ? onTap : null,
        child: cardContent, // Put the plain content inside the InkWell
      ),
    );

    // 3. FINAL FIX: Wrap the ENTIRE Card with ColorFiltered if out of stock
    if (!isStockAvailable) {
      return ColorFiltered(
        colorFilter: const ColorFilter.matrix(_grayscaleMatrix),
        child: productCard,
      );
    }

    return productCard;
  }

  // Helper for the red/orange banner
  Widget _buildOverlay(String text, Color color) {
    return Positioned(
      top: 12,
      right: 12,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          text,
          style: const TextStyle(
              color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
