import 'package:flutter/material.dart';


class CustomersScreen extends StatelessWidget {
  const CustomersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Customers'),
        backgroundColor: Colors.white,
      ),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('Customer Management'),
            SizedBox(height: 8),
            Text('Customer list will appear here', style: TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}
