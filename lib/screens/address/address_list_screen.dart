import 'package:flutter/material.dart';
import 'package:bumpicare/services/api_service.dart';
import 'add_address_screen.dart';

class AddressListScreen extends StatefulWidget {
  final bool fromCheckout; // agar checkout se aaya hai to true
  const AddressListScreen({super.key, this.fromCheckout = false});

  @override
  State<AddressListScreen> createState() => _AddressListScreenState();
}

class _AddressListScreenState extends State<AddressListScreen> {
  List addresses = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    fetchAddresses();
  }

  Future<void> fetchAddresses() async {
    final res = await ApiService().getAddresses();
    if (res.statusCode == 200 && res.data["success"]) {
      setState(() {
        addresses = res.data["address"];
        loading = false;
      });
    } else {
      setState(() => loading = false);
    }
  }

  void deleteAddress(int index) async {
    final res = await ApiService().deleteAddress(index);
    if (res.statusCode == 200 && res.data["success"]) {
      setState(() => addresses.removeAt(index));
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Address deleted")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("My Addresses")),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final added = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddAddressScreen()),
          );
          if (added == true) fetchAddresses();
        },
        label: const Text("Add New"),
        icon: const Icon(Icons.add_location_alt),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : addresses.isEmpty
              ? const Center(child: Text("No addresses found"))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: addresses.length,
                  itemBuilder: (context, i) {
                    final a = addresses[i];
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        title: Text(a["fullName"] ?? ""),
                        subtitle: Text(
                            "${a["addressLine"]}, ${a["city"]}, ${a["state"]}, ${a["pincode"]}\nPhone: ${a["phone"]}"),
                        trailing: PopupMenuButton(
                          onSelected: (val) async {
                            if (val == "edit") {
                              final edited = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => AddAddressScreen(editData: a, index: i),
                                ),
                              );
                              if (edited == true) fetchAddresses();
                            } else if (val == "delete") {
                              deleteAddress(i);
                            } else if (val == "select" && widget.fromCheckout) {
                              Navigator.pop(context, a);
                            }
                          },
                          itemBuilder: (_) => [
                            if (widget.fromCheckout)
                              const PopupMenuItem(
                                  value: "select", child: Text("Deliver Here")),
                            const PopupMenuItem(value: "edit", child: Text("Edit")),
                            const PopupMenuItem(value: "delete", child: Text("Delete")),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
