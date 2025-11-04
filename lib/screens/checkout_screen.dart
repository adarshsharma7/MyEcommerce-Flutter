import 'package:flutter/material.dart';
import 'package:my_app/providers/cart_provider.dart';
import 'package:my_app/screens/address/address_list_screen.dart';
import 'package:my_app/services/api_service.dart';
import 'package:my_app/services/razorpay_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  String paymentMethod = "cod";
  final TextEditingController addressCtrl = TextEditingController();
  final RazorpayService _razorpayService = RazorpayService();

  late List<dynamic> items = [];
  double totalPrice = 0.0;

  @override
  void initState() {
    super.initState();
    _razorpayService.init(
      onPaymentSuccess: _handlePaymentSuccess,
      onPaymentError: _handlePaymentError,
      onExternalWallet: _handleExternalWallet,
    );
  }

  @override
  void dispose() {
    addressCtrl.dispose();
    _razorpayService.dispose();
    super.dispose();
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Payment Successful ✅: ${response.paymentId}")),
    );

    // 1️⃣ Verify Payment
    final cartProv = Provider.of<CartProvider>(context, listen: false);
    final verifyRes = await ApiService().verifyPayment(
      isCart: true,
      razorpayOrderId: response.orderId!,
      razorpayPaymentId: response.paymentId!,
      razorpaySignature: response.signature!,
      address: addressCtrl.text,
    );

    // 2️⃣ Agar verify success hua, order place karo
    if (verifyRes.data["success"] == true) {
      await cartProv.fetchCart();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Order placed successfully ✅")),
      );
      Navigator.pushNamed(context, '/orders');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Payment verification failed ❌")),
      );
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Payment Failed ❌")));
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("External Wallet Selected: ${response.walletName}"),
      ),
    );
  }

  void placeOrder(Map<String, dynamic> orderData) async {
    if (addressCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select delivery address")),
      );
      return;
    }
    final cartProv = Provider.of<CartProvider>(context, listen: false);
    try {
      final api = ApiService();
      final res = await api.createCartOrder(address: addressCtrl.text);

      if (res.statusCode == 200 && res.data["success"] == true) {
        await cartProv.fetchCart();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Order placed successfully ✅")),
        );
        Navigator.pushNamed(context, '/orders');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res.data["message"] ?? "Failed to place order"),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final args =
        ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>? ??
        {};
    items = args["items"] ?? [];
    totalPrice = (args["totalPrice"] ?? 0.0).toDouble();

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ListView(
            children: [
              const Text(
                'Order Summary',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(height: 10),

              ...items.map<Widget>((item) {
                final product = item['product'];
                final quantity = item['quantity'] ?? 1;
                final price = (product['price'] ?? 0).toDouble();
                final image =
                    (product['images'] != null && product['images'].isNotEmpty)
                    ? product['images'][0]
                    : 'https://via.placeholder.com/100';
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      image,
                      width: 50,
                      height: 50,
                      fit: BoxFit.cover,
                    ),
                  ),
                  title: Text(product['name'] ?? ''),
                  subtitle: Text('₹${price.toStringAsFixed(0)} × $quantity'),
                  trailing: Text(
                    '₹${(price * quantity).toStringAsFixed(0)}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                );
              }).toList(),

              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Total Amount",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  Text(
                    "₹${totalPrice.toStringAsFixed(0)}",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 📍 Address Section
              InkWell(
                onTap: () async {
                  final selected = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const AddressListScreen(fromCheckout: true),
                    ),
                  );
                  if (selected != null) {
                    setState(() {
                      addressCtrl.text =
                          "${selected["fullName"]}, ${selected["addressLine"]}, ${selected["city"]}";
                    });
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade400),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          addressCtrl.text.isEmpty
                              ? "Select delivery address"
                              : addressCtrl.text,
                          style: TextStyle(
                            color: addressCtrl.text.isEmpty
                                ? Colors.grey
                                : Colors.black87,
                          ),
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios, size: 18),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // 💳 Payment Method
              const Text(
                'Select Payment Method',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 10),
              RadioListTile<String>(
                title: const Text('Cash on Delivery'),
                value: "cod",
                groupValue: paymentMethod,
                onChanged: (val) => setState(() => paymentMethod = val!),
              ),
              RadioListTile<String>(
                title: const Text('Online Payment (Razorpay)'),
                value: "razorpay",
                groupValue: paymentMethod,
                onChanged: (val) => setState(() => paymentMethod = val!),
              ),
              const SizedBox(height: 20),

              // 🛒 Place Order Button
              ElevatedButton.icon(
                onPressed: () async {
                  if (addressCtrl.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Please select a delivery address"),
                      ),
                    );
                    return;
                  }

                  if (paymentMethod == "razorpay") {
                    // 🟢 Step 1: Backend se Razorpay order create karo
                    final res = await ApiService().createRazorpayOrder(
                      amount: totalPrice,
                    );

                    if (res.data["success"] == true) {
                      final orderId = res.data["razorpayOrderId"];

                      // 🟢 Step 2: Razorpay checkout open karo
                      _razorpayService.openCheckout(
                        amount: totalPrice,
                        name: "Adarsh Store",
                        contact: "9999999999",
                        email: "user@example.com",
                        razorpayKey: dotenv.env['RAZORPAY_KEY_ID']!,
                        orderId: orderId,
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Failed to create Razorpay order"),
                        ),
                      );
                    }
                  } else {
                    // 🟣 COD case (simple order place hoga)
                    placeOrder({
                      "shippingAddress": addressCtrl.text,
                      "paymentMethod": "cod",
                      "cartItems": items,
                      "totalAmount": totalPrice,
                    });
                  }
                },

                icon: const Icon(Icons.shopping_bag_outlined),
                label: const Text("Place Order"),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
