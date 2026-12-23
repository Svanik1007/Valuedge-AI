import 'package:flutter/material.dart';

import 'chat_page.dart';

import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

import 'package:firebase_auth/firebase_auth.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:cloud_functions/cloud_functions.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  FirebaseFunctions.instance.useFunctionsEmulator('10.0.2.2', 5001);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const LoginPage(),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();

  final phoneController = TextEditingController();
  final passwordController = TextEditingController();

  String normalizePhone(String phone) {
    phone = phone.trim().replaceAll(" ", "");

    if (phone.startsWith("+91")) {
      phone = phone.substring(3);
    } else if (phone.startsWith("91") && phone.length == 12) {
      phone = phone.substring(2);
    }

    return "+91$phone";
  }

  String getLoginEmail(String phone) {
    String digits = normalizePhone(phone).replaceAll("+", "");
    return "$digits@phone.valuedge.invalid";
  }

  bool isPasswordVisible = false;

  @override
  void dispose() {
    phoneController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> login() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    try {
      // Sign in using Firebase Authentication
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: getLoginEmail(phoneController.text),
        password: passwordController.text,
      );

      if (!mounted) return;

      // Get the user's name from their Firebase profile
      final username = credential.user?.displayName ?? "User";

      // Navigate to the chatbot page
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => ChatPage(username: username)),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message ?? "Login failed")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(30),

            child: Form(
              key: _formKey,

              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,

                children: [
                  const Text(
                    "Welcome Back!",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 10),

                  const Text(
                    "Login to continue",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),

                  const SizedBox(height: 40),

                  TextFormField(
                    controller: phoneController,

                    decoration: const InputDecoration(
                      labelText: "Phone number",
                      hintText: "Enter your phone number",
                      border: OutlineInputBorder(),
                    ),

                    keyboardType: TextInputType.phone,

                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return "Please enter your phone number";
                      }

                      String phone = value.trim().replaceAll(" ", "");

                      if (phone.startsWith("+91")) {
                        phone = phone.substring(3);
                      } else if (phone.startsWith("91") && phone.length == 12) {
                        phone = phone.substring(2);
                      }

                      if (!RegExp(r'^[6-9][0-9]{9}$').hasMatch(phone)) {
                        return "Enter a valid 10-digit Indian mobile number";
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 20),

                  TextFormField(
                    controller: passwordController,

                    obscureText: !isPasswordVisible,

                    decoration: InputDecoration(
                      labelText: "Password",
                      hintText: "Enter your password",
                      border: const OutlineInputBorder(),

                      suffixIcon: IconButton(
                        icon: Icon(
                          isPasswordVisible
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),

                        onPressed: () {
                          setState(() {
                            isPasswordVisible = !isPasswordVisible;
                          });
                        },
                      ),
                    ),

                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return "Please enter your password";
                      }

                      if (value.length < 6) {
                        return "Password must be at least 6 characters";
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 25),

                  ElevatedButton(
                    onPressed: login,

                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),

                    child: const Text("Login", style: TextStyle(fontSize: 18)),
                  ),

                  TextButton(
                    onPressed: () {
                      print("Forgot Password clicked!");
                    },

                    child: const Text("Forgot Password?"),
                  ),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text("Dont have an account?"),

                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => RegistrationPage(),
                            ),
                          );
                        },
                        child: Text("Register"),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RegistrationPage extends StatefulWidget {
  const RegistrationPage({super.key});

  @override
  State<RegistrationPage> createState() => _RegistrationPageState();
}

class _RegistrationPageState extends State<RegistrationPage> {
  bool isPasswordVisible = false;
  bool isConfirmPasswordVisible = false;
  String verificationId = "";
  bool isPhoneVerified = false;
  PhoneAuthCredential? phoneCredential;
  final _formkey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final otpController = TextEditingController();

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    phoneController.dispose();
    otpController.dispose();

    super.dispose();
  }

  String normalizePhone(String phone) {
    phone = phone.trim().replaceAll(" ", "");

    if (phone.startsWith("+91")) {
      phone = phone.substring(3);
    } else if (phone.startsWith("91") && phone.length == 12) {
      phone = phone.substring(2);
    }

    return "+91$phone";
  }

  String getLoginEmail(String phone) {
    String normalizedPhone = normalizePhone(phone);

    String digits = normalizedPhone.replaceAll("+", "");

    return "$digits@phone.valuedge.invalid";
  }

  Future<void> sendOTP() async {
    String phone = normalizePhone(phoneController.text);

    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: phone,

      verificationCompleted: (PhoneAuthCredential credential) {
        setState(() {
          phoneCredential = credential;
        });
      },

      verificationFailed: (FirebaseAuthException e) {
        debugPrint("Firebase error code: ${e.code}");
        debugPrint("Firebase error message: ${e.message}");

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? "OTP verification failed")),
        );
      },

      codeSent: (String id, int? resendToken) {
        setState(() {
          verificationId = id;
        });

        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("OTP sent successfully!")));
      },

      codeAutoRetrievalTimeout: (String id) {
        verificationId = id;
      },
    );
  }

  Future<void> verifyOTP() async {
    try {
      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: otpController.text.trim(),
      );

      phoneCredential = credential;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("OTP entered. Ready to complete registration.")),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Invalid OTP. Please try again.")));
    }
  }

  Future<void> register() async {
    if (!_formkey.currentState!.validate()) {
      return;
    }

    // Check whether an OTP credential has been prepared
    if (phoneCredential == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Please verify your phone number first")),
      );
      return;
    }

    try {
      String phone = normalizePhone(phoneController.text);

      // Create Firebase account using the internal login email
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: getLoginEmail(phone),
            password: passwordController.text,
          );

      // Link the verified phone number to this account
      await credential.user!.linkWithCredential(phoneCredential!);

      // Save the user's actual name
      await credential.user!.updateDisplayName(nameController.text.trim());

      // Save profile in Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(credential.user!.uid)
          .set({
            'name': nameController.text.trim(),
            'email': emailController.text.trim(),
            'phone': phone,
            'phoneVerified': true,
            'createdAt': FieldValue.serverTimestamp(),
          });

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Registration successful!")));

      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? "Registration failed")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20),
          child: Form(
            key: _formkey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  "Create Account",
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
                ),

                SizedBox(height: 10),
                Text(
                  "Sign up to get started",
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),

                SizedBox(height: 40),
                TextFormField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: "Full Name",
                    hintText: "Enter your full name",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Please enter your name";
                    }
                    return null;
                  },
                ),

                SizedBox(height: 40),
                TextFormField(
                  controller: emailController,
                  decoration: InputDecoration(
                    labelText: "Email",
                    hintText: "Enter your email",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.email),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Please enter your email";
                    }
                    if (!value.contains('@') || !value.contains('.')) {
                      return "Please enter a valid email";
                    }
                    return null;
                  },
                ),

                SizedBox(height: 40),
                TextFormField(
                  controller: phoneController,
                  decoration: InputDecoration(
                    labelText: "Phone Number",
                    hintText: "Enter your phone number",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.phone),
                  ),
                  keyboardType: TextInputType.phone,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Please enter your phone number";
                    }

                    String phone = value.trim();

                    // Remove +91 or spaces if the user enters them
                    phone = phone.replaceAll(" ", "");

                    if (phone.startsWith("+91")) {
                      phone = phone.substring(3);
                    }

                    if (phone.startsWith("91") && phone.length == 12) {
                      phone = phone.substring(2);
                    }

                    if (!RegExp(r'^[6-9][0-9]{9}$').hasMatch(phone)) {
                      return "Enter a valid 10-digit Indian mobile number";
                    }

                    return null;
                  },
                ),

                SizedBox(height: 15),
                ElevatedButton(onPressed: sendOTP, child: Text("Send OTP")),
                if (verificationId.isNotEmpty) ...[
                  SizedBox(height: 20),

                  TextFormField(
                    controller: otpController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: "Enter OTP",
                      hintText: "Enter the 6-digit code",
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.verified_user),
                    ),
                  ),

                  SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: verifyOTP,
                    child: Text("Verify OTP"),
                  ),
                ],

                SizedBox(height: 40),
                TextFormField(
                  controller: passwordController,
                  obscureText: !isPasswordVisible,
                  decoration: InputDecoration(
                    labelText: "Password",
                    hintText: "Enter your password",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.lock),
                    suffixIcon: IconButton(
                      icon: Icon(
                        isPasswordVisible
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setState(() {
                          isPasswordVisible = !isPasswordVisible;
                        });
                      },
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Please enter a password";
                    }
                    if (value.length < 6) {
                      return "Password must be atleast 6 characters";
                    }
                    return null;
                  },
                ),

                SizedBox(height: 20),
                TextFormField(
                  controller: confirmPasswordController,
                  obscureText: !isConfirmPasswordVisible,
                  decoration: InputDecoration(
                    labelText: "Confirm Password",
                    hintText: "Re-enter your password",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                        isConfirmPasswordVisible
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setState(() {
                          isConfirmPasswordVisible = !isConfirmPasswordVisible;
                        });
                      },
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Please confirm your password";
                    }
                    if (value != passwordController.text) {
                      return "Passwords do not match";
                    }
                    return null;
                  },
                ),

                SizedBox(height: 25),
                ElevatedButton(
                  onPressed: register,
                  child: Text("Create Account", style: TextStyle(fontSize: 18)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                ),

                SizedBox(height: 15),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text("Already have an account"),

                    TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      child: Text("Login"),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
