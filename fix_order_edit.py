with open('/app/lib/screens/order_edit_screen.dart', 'r') as f:
    content = f.read()

content = content.replace("""    _items = widget.order.items
        .map((li) => OrderItem(
              product: Product(
                id: li.productId,
                code: li.code,
                name: li.name,
                price: li.price,
                createdAt: widget.order.date,
              ),
              quantity: li.quantity,
            ))
        .toList();""", """    _items = widget.order.items
        .map((li) => OrderItem(
              product: Product(
                id: li.productId,
                code: li.code,
                name: li.name,
                price: li.price,
                description: '',
                imageBase64: '',
                stockQuantity: 1,
                createdAt: widget.order.date.toIso8601String(),
              ),
              quantity: li.quantity,
            ))
        .toList();""")

with open('/app/lib/screens/order_edit_screen.dart', 'w') as f:
    f.write(content)
