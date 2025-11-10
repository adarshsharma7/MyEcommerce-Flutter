import 'package:flutter/material.dart';
import 'package:bumpicare/models/orders.dart';
import '../services/api_service.dart';
import 'package:bumpicare/widgets/cancel_order_dialog.dart';


class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  bool loading = true;
  String? error;
  List orders = [];

  @override
  void initState() {
    super.initState();
    fetchOrders();
  }

  Future<void> fetchOrders() async {
    try {
      final res = await ApiService().getMyOrders();
      if (res.statusCode == 200 && res.data["success"] == true) {
        final List data = res.data["orders"] ?? [];
        setState(() {
          orders = data.map((e) => Order.fromJson(e)).toList();
          loading = false;
        });
      } else {
        setState(() {
          error = res.data["message"] ?? "Failed to fetch orders";
          loading = false;
        });
      }
    } catch (e) {
      setState(() {
        error = "Something went wrong. Please try again later.";
        loading = false;
      });
    }
  }

  Future<void> cancelOrder(String orderId) async {
    try {
      final res = await ApiService().cancelOrder(orderId);
      if (res.statusCode == 200 && res.data["success"] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Order cancelled successfully")),
        );
        fetchOrders();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res.data["message"] ?? "Failed to cancel order"),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Error cancelling order")));
    }
  }

  Widget buildStatusTracker(String status) {
    final steps = ["Processing", "Shipped", "Delivered"];
    int activeStep = steps.indexOf(status);
    if (activeStep == -1) activeStep = 0;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: steps.map((s) {
        final isDone = steps.indexOf(s) <= activeStep;
        return Column(
          children: [
            CircleAvatar(
              radius: 10,
              backgroundColor: isDone ? Colors.green : Colors.grey.shade300,
              child: Icon(Icons.check, size: 12, color: Colors.white),
            ),
            const SizedBox(height: 4),
            Text(
              s,
              style: TextStyle(
                fontSize: 12,
                color: isDone ? Colors.green : Colors.grey,
                fontWeight: isDone ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("My Orders")),
      body: SafeArea(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : error != null
            ? Center(child: Text(error!))
            : orders.isEmpty
            ? const Center(child: Text("No orders found"))
            : RefreshIndicator(
                onRefresh: fetchOrders,
                child: ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header Row
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  "Order #${order.id.substring(0, 6)}",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: order.status == "Delivered"
                                        ? Colors.green.shade100
                                        : order.status == "Cancelled"
                                        ? Colors.red.shade100
                                        : Colors.orange.shade100,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    order.status,
                                    style: TextStyle(
                                      color: order.status == "Delivered"
                                          ? Colors.green
                                          : order.status == "Cancelled"
                                          ? Colors.red
                                          : Colors.orange,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),

                            // Items
                            Column(
                              children: order.items.map<Widget>((item) {
                                return ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.network(
                                      item.image,
                                      width: 50,
                                      height: 50,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  title: Text(item.name),
                                  subtitle: Text(
                                    "Qty: ${item.quantity} | ₹${item.price}",
                                  ),
                                );
                              }).toList(), // ✅ ab ye List<Widget> return karega
                            ),

                            const Divider(),
                            buildStatusTracker(order.status),

                            const SizedBox(height: 10),
                            Text(
                              "Total: ₹${order.totalAmount.toStringAsFixed(0)}",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              "Payment: ${order.paymentMethod} (${order.paymentStatus})",
                              style: const TextStyle(color: Colors.grey),
                            ),
                            Text(
                              "Placed on: ${order.createdAt.toLocal().toString().split('.')[0]}",
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 12,
                              ),
                            ),

                            const SizedBox(height: 10),
                            if (order.status == "Processing")
                              ElevatedButton.icon(
                                onPressed: () {
                                  showCancelOrderDialog(
                                    context: context,
                                    onConfirm: () async {
                                      await cancelOrder(order.id);
                                    },
                                  );
                                },
                                icon: const Icon(Icons.cancel),
                                label: const Text("Cancel Order"),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(double.infinity, 45),
                                ),
                              )
                            else if (order.status == "Shipped")
                              const Text(
                                "Your item has been shipped 📦",
                                style: TextStyle(
                                  color: Colors.green,
                                  fontWeight: FontWeight.w500,
                                ),
                              )
                            else if (order.status == "Delivered")
                              const Text(
                                "Order delivered successfully 🎉",
                                style: TextStyle(
                                  color: Colors.green,
                                  fontWeight: FontWeight.bold,
                                ),
                              )
                            else if (order.status == "Cancelled")
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    "Order cancelled ❌",
                                    style: TextStyle(
                                      color: Colors.red,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  if (order.paymentStatus.contains("Refund"))
                                    Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        "Refund Status: ${order.refundStatus ?? 'Processing...'}",
                                        style: const TextStyle(
                                          color: Colors.orange,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }
}
