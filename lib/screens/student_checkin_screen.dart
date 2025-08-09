import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../fingerprint_auth.dart';

class StudentCheckInScreen extends StatelessWidget {
  const StudentCheckInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Check-In'),
        centerTitle: true,
        backgroundColor: Colors.green,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.fingerprint,
              size: 100,
              color: Colors.green,
            ),
            const SizedBox(height: 20),
            const Text(
              'Place your finger on the sensor to check in',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 40),
            ElevatedButton.icon(
              onPressed: () {
                // TODO: Add fingerprint check-in logic here
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Fingerprint scanned!')),
                );
              },
              icon: const Icon(Icons.fingerprint),
              label: const Text('Check In'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
              ),
            ),
            const SizedBox(height: 20),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Back to Dashboard'),
            ),
          ],
        ),
      ),
    );
  }
}



class RegisterStudentScreen extends StatefulWidget {
  const RegisterStudentScreen({Key? key}) : super(key: key);

  @override
  State<RegisterStudentScreen> createState() => _RegisterStudentScreenState();
}

class _RegisterStudentScreenState extends State<RegisterStudentScreen> {
  final _formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final matricController = TextEditingController();
  final departmentController = TextEditingController();
  final levelController = TextEditingController();

  String? fingerprintData;
  bool _loading = false;

  Future<void> _captureFingerprint() async {
    final fingerprintAuth = FingerprintAuth();
    final available = await fingerprintAuth.isBiometricAvailable();

    if (!available) {
      _showMessage("Biometric not available");
      return;
    }

    final authenticated = await fingerprintAuth.authenticate();

    if (authenticated) {
      setState(() {
        fingerprintData = "mock_fingerprint_1234";
      });
      _showMessage("Fingerprint captured successfully");
    } else {
      _showMessage("Authentication failed");
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    if (fingerprintData == null) {
      _showMessage("Please capture fingerprint first");
      return;
    }

    setState(() => _loading = true);

    final url = Uri.parse("https://bioattend.capitaloptions.us/api/attendance/checkin");

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': nameController.text.trim(),
          'matric_number': matricController.text.trim(),
          'department': departmentController.text.trim(),
          'level': levelController.text.trim(),
          'fingerprint_data': fingerprintData,
        }),
      );

      final res = jsonDecode(response.body);

      if (response.statusCode == 201) {
        _showMessage("✅ Student registered successfully");
        Navigator.pop(context);
      } else {
        _showMessage(res['message'] ?? "Registration failed");
      }
    } catch (e) {
      _showMessage("Error: $e");
    } finally {
      setState(() => _loading = false);
    }
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
        validator: (value) => value!.isEmpty ? "Enter $label" : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Register Student"),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildTextField(nameController, "Full Name"),
              _buildTextField(matricController, "Matric Number"),
              _buildTextField(departmentController, "Department"),
              _buildTextField(levelController, "Level"),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _captureFingerprint,
                icon: const Icon(Icons.fingerprint),
                label: Text(
                  fingerprintData == null
                      ? "Scan Fingerprint"
                      : "Fingerprint Captured",
                ),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _loading ? null : _submitForm,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                ),
                child: _loading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("Register Student"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
