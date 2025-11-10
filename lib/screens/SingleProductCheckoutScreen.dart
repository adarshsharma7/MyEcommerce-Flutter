import 'package:flutter/material.dart';
import 'package:bumpicare/screens/address/address_list_screen.dart';
import 'package:bumpicare/services/api_service.dart';
import 'package:bumpicare/services/razorpay_service.dart';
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
  final TextEditingController noteCtrl = TextEditingController();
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
    noteCtrl.dispose();
    _razorpayService.dispose();
    super.dispose();
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Payment Successful ✅: ${response.paymentId}")),
    );

    final verifyRes = await ApiService().verifyPayment(
      isCart: false,
      razorpayOrderId: response.orderId ?? '',
      razorpayPaymentId: response.paymentId ?? '',
      razorpaySignature: response.signature ?? '',
      productId: product.id,
      quantity: quantity,
      address: addressCtrl.text,
    );

    if (verifyRes.data["success"] == true) {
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
      SnackBar(content: Text("External Wallet: ${response.walletName}")),
    );
  }

  Future<void> _startRazorpayCheckout(double amount) async {
    final res = await ApiService().createRazorpayOrder(amount: amount);
    if (res.data["success"] == true) {
      final orderId = res.data["razorpayOrderId"];
      _razorpayService.openCheckout(
        amount: amount,
        name: product.name ?? "Product",
        contact: "9999999999",
        email: "user@example.com",
        razorpayKey: dotenv.env['RAZORPAY_KEY_ID'] ?? '',
        orderId: orderId,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to create Razorpay order")),
      );
    }
  }

  // COD place
  void placeOrderCOD(Map<String, dynamic> orderData) async {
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
        note: noteCtrl.text,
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
    double price = product.price.toDouble();
    final image = product.images.isNotEmpty
        ? product.images[0]
        : 'https://via.placeholder.com/150';
    final subtotal = price * quantity;

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout'), elevation: 0),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ListView(
            children: [
              // order summary
              const Text(
                'Order Summary',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(height: 12),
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
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('₹${price.toStringAsFixed(0)}'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        IconButton(
                          onPressed: () {
                            if (quantity > 1) setState(() => quantity--);
                          },
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Text('$quantity', style: const TextStyle(fontSize: 16)),
                        IconButton(
                          onPressed: () => setState(() => quantity++),
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                  ],
                ),
                trailing: Text(
                  '₹${subtotal.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
              ),

              const Divider(),
              const SizedBox(height: 8),

              // address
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
                    setState(
                      () => addressCtrl.text =
                          "${selected["fullName"]}, ${selected["addressLine"]}, ${selected["city"]}",
                    );
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(8),
                    color: Colors.white,
                  ),
                  child: Row(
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
              const SizedBox(height: 12),

              // additional note
              TextField(
                controller: noteCtrl,
                decoration: InputDecoration(
                  hintText: 'Additional Note',
                  filled: true,
                  fillColor: Colors.yellow.shade50,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                ),
                maxLines: 2,
              ),

              const SizedBox(height: 16),

              // payment methods
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                  color: Colors.white,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Payment Method',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Radio(
                          value: "cod",
                          groupValue: paymentMethod,
                          onChanged: (v) =>
                              setState(() => paymentMethod = v as String),
                        ),
                        const SizedBox(width: 6),
                        const Expanded(child: Text('Cash on Delivery')),
                        Text(
                          '₹${subtotal.toStringAsFixed(0)}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Radio(
                          value: "razorpay",
                          groupValue: paymentMethod,
                          onChanged: (v) =>
                              setState(() => paymentMethod = v as String),
                        ),
                        const SizedBox(width: 6),
                        const Expanded(child: Text('Online Payment')),
                        Text(
                          '₹${subtotal.toStringAsFixed(0)}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // pay button
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Amount to be Paid',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          '₹${subtotal.toStringAsFixed(0)}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () async {
                          if (addressCtrl.text.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  "Please select a delivery address",
                                ),
                              ),
                            );
                            return;
                          }

                          if (paymentMethod == "razorpay") {
                            await _startRazorpayCheckout(subtotal);
                          } else {
                            placeOrderCOD({
                              "product": product,
                              "quantity": quantity,
                            });
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF06A096),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          paymentMethod == "razorpay"
                              ? "Pay ₹${subtotal.toStringAsFixed(0)}"
                              : "Place Order (COD)",
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
