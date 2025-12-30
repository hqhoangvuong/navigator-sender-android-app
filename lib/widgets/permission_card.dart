import 'package:flutter/material.dart';

class PermissionCard extends StatelessWidget {
  final String title;
  final String description;
  final bool isGranted;
  final VoidCallback? onRequest;
  
  const PermissionCard({
    super.key,
    required this.title,
    required this.description,
    required this.isGranted,
    this.onRequest,
  });
  
  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        leading: Icon(
          isGranted ? Icons.check_circle : Icons.error_outline,
          color: isGranted ? Colors.green : Colors.orange,
        ),
        title: Text(title),
        subtitle: Text(description),
        trailing: isGranted
            ? const Icon(Icons.check, color: Colors.green)
            : ElevatedButton(
                onPressed: onRequest,
                child: const Text('Grant'),
              ),
      ),
    );
  }
}

