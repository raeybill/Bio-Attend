import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../fingerprint_auth.dart';

class RegisterStudentScreen extends StatefulWidget {
  const RegisterStudentScreen({Key? key}) : super(key: key);

  @override
  _RegisterStudentScreenState createState() => _RegisterStudentScreenState();
}

class _RegisterStudentScreenState extends State<RegisterStudentScreen> {
  final _formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final matricController = TextEditingController();
  final departmentController = TextEditingController();
  final levelController = TextEditingController();

  String? fingerprintData;
  bool isSubmitting = false;
  Map<String, dynamic>? registeredStudent;

  Future<void> _captureFingerprint() async {
    final fingerprintAuth = FingerprintAuth();
    final available = await fingerprintAuth.isBiometricAvailable();

    if (!available) {
      _showSnack("Biometric not available on this device", isError: true);
      return;
    }

    final authenticated = await fingerprintAuth.authenticate();
    if (authenticated) {
      // Replace this mock with real fingerprint data if/when you capture it
      setState(() {
        fingerprintData = "mock_fingerprint_1234";
      });
      _showSnack("Fingerprint authenticated");
    } else {
      _showSnack("Fingerprint authentication failed", isError: true);
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    if (fingerprintData == null) {
      _showSnack("Please capture a fingerprint before registering", isError: true);
      return;
    }

    setState(() {
      isSubmitting = true;
      registeredStudent = null;
    });

    final url = Uri.parse("https://bioattend.capitaloptions.us/api/register-student");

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

      final resBody = jsonDecode(response.body);

      if (response.statusCode == 201 || response.statusCode == 200) {
        _showSnack("Student registered successfully");
        // If API returns the created student, show it in UI
        if (resBody is Map && resBody['data'] != null) {
          setState(() {
            registeredStudent = Map<String, dynamic>.from(resBody['data']);
          });
        } else if (resBody is Map && resBody['student'] != null) {
          setState(() {
            registeredStudent = Map<String, dynamic>.from(resBody['student']);
          });
        }
        // Optionally clear form:
        // _clearForm();
      } else {
        final message = (resBody is Map && resBody['message'] != null)
            ? resBody['message']
            : 'Registration failed';
        _showSnack(message, isError: true);
      }
    } catch (e) {
      _showSnack("Network error: $e", isError: true);
    } finally {
      setState(() {
        isSubmitting = false;
      });
    }
  }

  void _clearForm() {
    nameController.clear();
    matricController.clear();
    departmentController.clear();
    levelController.clear();
    setState(() {
      fingerprintData = null;
      registeredStudent = null;
    });
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    matricController.dispose();
    departmentController.dispose();
    levelController.dispose();
    super.dispose();
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text("Register Student"),
        backgroundColor: Colors.indigo,
      ),
      body: GestureDetector(
        // dismiss keyboard on tap outside
        onTap: () => FocusScope.of(context).unfocus(),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: ListView(
            children: [
              // Heading
              Text(
                "New Student Registration",
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                "Enter the student details and capture a fingerprint to register.",
                style: theme.textTheme.bodyMedium,
              ),

              // Form
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: nameController,
                      decoration: _inputDecoration("Full Name"),
                      validator: (v) => v == null || v.trim().isEmpty ? "Enter name" : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: matricController,
                      decoration: _inputDecoration("Matric Number"),
                      validator: (v) => v == null || v.trim().isEmpty ? "Enter matric number" : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: departmentController,
                      decoration: _inputDecoration("Department"),
                      validator: (v) => v == null || v.trim().isEmpty ? "Enter department" : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: levelController,
                      decoration: _inputDecoration("Level"),
                      validator: (v) => v == null || v.trim().isEmpty ? "Enter level" : null,
                    ),
                    const SizedBox(height: 18),

                    // Fingerprint button
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _captureFingerprint,
                            icon: Icon(Icons.fingerprint, color: fingerprintData == null ? Colors.indigo : Colors.green),
                            label: Text(
                              fingerprintData == null ? "Scan Fingerprint" : "Fingerprint Captured",
                              style: TextStyle(color: fingerprintData == null ? Colors.indigo : Colors.green),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: fingerprintData == null ? Colors.indigo : Colors.green),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              padding: EdgeInsets.symmetric(vertical: 14),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    // Submit button
                    ElevatedButton(
                      onPressed: isSubmitting ? null : _submitForm,
                      style: ElevatedButton.styleFrom(
                        minimumSize: Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        backgroundColor: Colors.indigo,
                      ),
                      child: isSubmitting
                          ? SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white))
                          : Text("Register Student"),
                    ),

                    const SizedBox(height: 16),

                    // Clear form button
                    TextButton(
                      onPressed: isSubmitting ? null : _clearForm,
                      child: Text("Reset form"),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Registered student card (if available)
              if (registeredStudent != null) ...[
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Registered Student", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.indigo)),
                        const SizedBox(height: 8),
                        Text("Name: ${registeredStudent!['name'] ?? '-'}"),
                        Text("Matric: ${registeredStudent!['matric_number'] ?? '-'}"),
                        Text("Dept: ${registeredStudent!['department'] ?? '-'}"),
                        Text("Level: ${registeredStudent!['level'] ?? '-'}"),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: () {
                            // optional: navigate to check-in screen or clear
                          },
                          icon: Icon(Icons.check),
                          label: Text("Done"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                          ),
                        )
                      ],
                    ),
                  ),
                ),
              ]
            ],
          ),
        ),
      ),
    );
  }
}
