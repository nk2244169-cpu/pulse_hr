import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const PulseHRApp());
}

class PulseHRApp extends StatelessWidget {
  const PulseHRApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PulseHR',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: const Color(0xff1e3a8a), // Corporate Blue
        scaffoldBackgroundColor: const Color(0xfff8fafc),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff1e3a8a)),
        useMaterial3: true,
      ),
      home: const AuthGate(),
    );
  }
}

// =============== 1. AUTH GATE (Checks Login Status) ===============
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasData) {
          return const HomeScreen(); // Logged In -> Home Screen
        }
        return const LoginScreen(); // Not Logged In -> Login Screen
      },
    );
  }
}

// =============== 2. LOGIN SCREEN ===============
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  void _login() async {
    setState(() => _isLoading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Authentication Failed'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.blur_on, size: 80, color: Color(0xff1e3a8a)),
              const SizedBox(height: 16),
              const Text('PulseHR', textAlign: TextAlign.center, style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xff1e3a8a))),
              const Text('Employee Portal Login', textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: Colors.grey)),
              const SizedBox(height: 32),
              TextField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'Company Email', border: OutlineInputBorder()),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passwordController,
                decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder()),
                obscureText: true,
              ),
              const SizedBox(height: 24),
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                onPressed: _login,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xff1e3a8a),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Sign In', style: TextStyle(color: Colors.white, fontSize: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============== 3. HOME SCREEN ===============
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedMood = '';
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String get currentUserId => FirebaseAuth.instance.currentUser?.uid ?? "unknown_user";
  String get currentUserEmail => FirebaseAuth.instance.currentUser?.email ?? "Employee";

  void _updateMoodInFirebase(String moodLabel) async {
    try {
      await _firestore.collection('users').doc(currentUserId).set({
        'email': currentUserEmail,
        'currentMood': moodLabel,
        'lastMoodUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      setState(() => _selectedMood = moodLabel);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Mood "$moodLabel" syncs to HR Cloud!')));
    } catch (e) {
      debugPrint("Error: $e");
    }
  }

  void _toggleChecklistItem(String docId, bool currentStatus) async {
    try {
      await _firestore.collection('onboarding_checklist').doc(docId).update({'isCompleted': !currentStatus});
    } catch (e) {
      debugPrint("Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PulseHR', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: const Color(0xff1e3a8a),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore.collection('onboarding_checklist').where('userId', isEqualTo: currentUserId).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];
          int completedCount = docs.where((doc) => doc['isCompleted'] == true).length;
          double progress = docs.isEmpty ? 0.0 : (completedCount / docs.length);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Welcome, $currentUserEmail 👋', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Text('Secure corporate session active.', style: TextStyle(fontSize: 13, color: Colors.grey)),
                const SizedBox(height: 24),
                _buildMoodOMeter(),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Your Onboarding Checklist', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    Text('${(progress * 100).toInt()}% Done', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xff1e3a8a))),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 10,
                    backgroundColor: Colors.grey[200],
                    valueColor: const AlwaysStoppedAnimation<Color>(Color(0xff10b981)),
                  ),
                ),
                const SizedBox(height: 16),
                docs.isEmpty
                    ? Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.blue.withOpacity(0.05), borderRadius: BorderRadius.circular(8)),
                  child: const Text("💡 Quick Setup Tip: Go to Firestore Console, create a collection named 'onboarding_checklist' and add a document with field 'userId' equal to your current User UID to see tasks here live!"),
                )
                    : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final item = docs[index];
                    final docId = item.id;
                    final bool isCompleted = item['isCompleted'] ?? false;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
                      color: Colors.white,
                      child: ListTile(
                        leading: Checkbox(
                          value: isCompleted,
                          activeColor: const Color(0xff10b981),
                          onChanged: (_) => _toggleChecklistItem(docId, isCompleted),
                        ),
                        title: Text(item['title'] ?? '', style: TextStyle(fontWeight: FontWeight.w600, decoration: isCompleted ? TextDecoration.lineThrough : null, color: isCompleted ? Colors.grey : const Color(0xff0f172a))),
                        subtitle: Text(item['subtitle'] ?? '', style: const TextStyle(fontSize: 12)),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildMoodOMeter() {
    final List<Map<String, String>> moods = [
      {'emoji': '😊', 'label': 'Great'},
      {'emoji': '😐', 'label': 'Okay'},
      {'emoji': '😫', 'label': 'Stressed'},
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('How are you feeling today?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: moods.map((mood) {
              bool isSelected = _selectedMood == mood['label'];
              return GestureDetector(
                onTap: () => _updateMoodInFirebase(mood['label']!),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xff1e3a8a).withOpacity(0.1) : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: isSelected ? const Color(0xff1e3a8a) : Colors.transparent, width: 1.5),
                  ),
                  child: Column(
                    children: [
                      Text(mood['emoji']!, style: const TextStyle(fontSize: 32)),
                      const SizedBox(height: 4),
                      Text(mood['label']!, style: TextStyle(fontSize: 12, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, color: isSelected ? const Color(0xff1e3a8a) : Colors.grey[700])),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}