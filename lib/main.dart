import 'dart:async';
import 'package:flutter/material.dart';
import 'ui/admin_home_page.dart';

void main() {
  runApp(const AdminApp());
}

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Panel Administrador',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: const SimpleSplash(), // 👈 Splash dentro del main
    );
  }
}

class SimpleSplash extends StatefulWidget {
  const SimpleSplash({super.key});

  @override
  State<SimpleSplash> createState() => _SimpleSplashState();
}

class _SimpleSplashState extends State<SimpleSplash> {
  @override
  void initState() {
    super.initState();

    // Espera 2 segundos y entra al home
    Timer(const Duration(seconds: 2), () {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AdminHomePage()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.energy_savings_leaf_rounded,
              size: 100,
              color: Colors.green.shade700,
            ),
            const SizedBox(height: 15),
            Text(
              "Los Jardines de San Juan",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.green.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
  