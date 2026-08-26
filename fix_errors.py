import sys

# Fix Add Product Screen
with open('/app/lib/screens/add_product_screen.dart', 'r') as f:
    content = f.read()

content = content.replace("createdAt: DateTime.now(),", "createdAt: DateTime.now().toIso8601String(),")

with open('/app/lib/screens/add_product_screen.dart', 'w') as f:
    f.write(content)

# Fix Order Edit Screen
with open('/app/lib/screens/order_edit_screen.dart', 'r') as f:
    content = f.read()

content = content.replace("createdAt: DateTime.now(),", "createdAt: DateTime.now().toIso8601String(),")
content = content.replace("""        final restockedProduct = Product(
          id: item.productId,
          code: item.productCode,
          name: item.productName,
          price: item.unitPrice,
        );""", """        final restockedProduct = Product(
          id: item.productId,
          code: item.productCode,
          name: item.productName,
          price: item.unitPrice,
          description: '',
          imageBase64: '',
          stockQuantity: 1, // Restock 1 by default
          createdAt: DateTime.now().toIso8601String(),
        );""")


with open('/app/lib/screens/order_edit_screen.dart', 'w') as f:
    f.write(content)
