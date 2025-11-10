import 'package:flutter/material.dart';
import 'package:bumpicare/services/api_service.dart';

class AddAddressScreen extends StatefulWidget {
  final Map<String, dynamic>? editData;
  final int? index; // 👈 yeh add kiya

  const AddAddressScreen({super.key, this.editData, this.index});

  @override
  State<AddAddressScreen> createState() => _AddAddressScreenState();
}

class _AddAddressScreenState extends State<AddAddressScreen> {
  final _formKey = GlobalKey<FormState>();
  final api = ApiService();

  final Map<String, dynamic> data = {
    "fullName": "",
    "phone": "",
    "pincode": "",
    "city": "",
    "state": "",
    "country": "",
    "addressLine": "",
  };

  @override
  void initState() {
    super.initState();
    if (widget.editData != null) {
      data.addAll(
        widget.editData!.map((key, value) => MapEntry(key, value.toString())),
      );
    }
  }

  Future<void> saveAddress() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    try {
      if (widget.editData == null) {
        // Add new address
        await api.addAddress(data);
      } else {
        // Edit existing address
        await api.editAddress(widget.editData!["_id"], data);
      }

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Something went wrong!")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.editData != null;

    return Scaffold(
      appBar: AppBar(title: Text(editing ? "Edit Address" : "Add New Address")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              buildField("Full Name", "fullName"),
              buildField("Phone Number", "phone", type: TextInputType.phone),
              buildField("Pincode", "pincode", type: TextInputType.number),
              buildField("City", "city"),
              buildField("State", "state"),
              buildField("Country", "country"),
              buildField("Address Line", "addressLine", maxLines: 2),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: saveAddress,
                icon: const Icon(Icons.save),
                label: Text(editing ? "Update Address" : "Save Address"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange.shade700,
                  minimumSize: const Size(double.infinity, 48),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildField(
    String label,
    String key, {
    TextInputType type = TextInputType.text,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        initialValue: data[key],
        keyboardType: type,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        ),
        validator: (val) => val == null || val.isEmpty ? "Required" : null,
        onSaved: (val) => data[key] = val ?? "",
      ),
    );
  }
}
