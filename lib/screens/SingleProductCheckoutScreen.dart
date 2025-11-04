import 'package:flutter/material.dart';
import 'package:my_app/screens/address/address_list_screen.dart';
import 'package:my_app/services/api_service.dart';
import 'package:my_app/services/razorpay_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

class SingleProductCheckoutScreen extends StatefulWidget {
  const SingleProductCheckoutScreen({super.key});

  @override
  State<SingleProductCheckoutScreen> createState() =>
      _SingleProductCheckoutScreenState();
}

class _SingleProductCheckoutScreenState
    extends State<SingleProductCheckoutScreen> {
  String paymentMethod = "cod";
  final TextEditingController addressCtrl = TextEditingController();
  final RazorpayService _razorpayService = RazorpayService();

  int quantity = 1;
  late dynamic product;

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

  // ✅ Payment Success
  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Payment Successful ✅: ${response.paymentId}")),
    );

    // 1️⃣ Verify Payment Backend pe and place order 
    final verifyRes = await ApiService().verifyPayment(
      isCart:false,
      razorpayOrderId: response.orderId!,
      razorpayPaymentId: response.paymentId!,
      razorpaySignature: response.signature!,
      productId: product.id,
      quantity: quantity,
      address: addressCtrl.text,
    );

    if (verifyRes.data["success"] == true) {
      // 2️⃣ Place Order after verification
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

  // ❌ Payment Failed
  void _handlePaymentError(PaymentFailureResponse response) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Payment Failed ❌")));
  }

  // 💳 External Wallet
  void _handleExternalWallet(ExternalWalletResponse response) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("External Wallet: ${response.walletName}")),
    );
  }

  // 🛍️ Place Order COD
  void placeOrder(Map<String, dynamic> orderData) async {
    if (addressCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select delivery address")),
      );
      return;
    }

    try {
      final api = ApiService();
      final res = await api.createSingleOrder(
        productId: orderData["product"].id,
        quantity: orderData["quantity"],
        address: addressCtrl.text,
      );

      if (res.statusCode == 200 && res.data["success"] == true) {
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
    product = args["product"];
    double price = product.price;
    final image = product.images.isNotEmpty
        ? product.images[0]
        : 'https://via.placeholder.com/100';
    final total = price * quantity;

    return Scaffold(
      appBar: AppBar(title: const Text('Buy Now')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ListView(
            children: [
              const Text(
                'Order Summary',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(height: 12),

              // 🧾 Product Info
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    image,
                    width: 70,
                    height: 70,
                    fit: BoxFit.cover,
                  ),
                ),
                title: Text(
                  product.name ?? '',
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 16,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('₹${price.toStringAsFixed(0)}'),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        IconButton(
                          onPressed: () {
                            if (quantity > 1) {
                              setState(() => quantity--);
                            }
                          },
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Text('$quantity', style: const TextStyle(fontSize: 16)),
                        IconButton(
                          onPressed: () {
                            setState(() => quantity++);
                          },
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                  ],
                ),
                trailing: Text(
                  '₹${total.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
              ),
              const Divider(),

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
                      amount: total,
                    
                    );

                    if (res.data["success"] == true) {
                      final orderId = res.data["razorpayOrderId"];

                      // 🟢 Step 2: Razorpay checkout open karo
                      _razorpayService.openCheckout(
                        amount: total,
                        name: product.name ?? "Product",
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
                    // 🟣 COD case (direct order)
                    placeOrder({
                      "product": product,
                      "quantity": quantity,
                      "address": addressCtrl.text,
                      "paymentMethod": "cod",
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
