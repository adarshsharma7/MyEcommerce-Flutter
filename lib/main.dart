import 'package:flutter/material.dart';
import 'package:my_app/screens/SingleProductCheckoutScreen.dart';
import 'package:my_app/screens/address/add_address_screen.dart';
import 'package:my_app/screens/checkout_screen.dart';
import 'package:my_app/screens/my_orders_screen.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/wishlist_provider.dart';
import 'screens/home_screen.dart';
import 'screens/cart_screen.dart';
import 'screens/wishlist_screen.dart';
import 'screens/product_detail_screen.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized(); // Required before SharedPreferences
  final auth = AuthProvider();
  await auth.loadUser();
  await dotenv.load(fileName: ".env");
  runApp(MyApp(auth: auth));
}

class MyApp extends StatelessWidget {
  final AuthProvider auth;
  const MyApp({super.key, required this.auth});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => WishlistProvider()),
      ],
      child: MaterialApp(
        title: 'MyEcommerce',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(primarySwatch: Colors.indigo),
        initialRoute: '/',
        routes: {
          '/': (_) => const HomeScreen(),
          '/cart': (_) => CartScreen(),
          '/wishlist': (_) => WishlistScreen(),
          '/myOrder': (_) => MyOrdersScreen(),
          '/addAddress': (_) => AddAddressScreen(),
          '/checkout': (context) => const CheckoutScreen(),
          '/buyNow': (context) => const SingleProductCheckoutScreen(),
        },
        onGenerateRoute: (settings) {
          if (settings.name?.startsWith('/product/') ?? false) {
            final id = settings.name!.replaceFirst('/product/', '');
            return MaterialPageRoute(
              builder: (_) => ProductDetailScreen(productId: id),
            );
          }
          return null;
        },
      ),
    );
  }
}
