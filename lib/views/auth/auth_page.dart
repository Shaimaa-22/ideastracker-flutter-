import 'package:code22/views/ideas/ideas_navigation_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:postgres/postgres.dart';
import 'package:bcrypt/bcrypt.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../../utils/app_theme.dart';
import '../../views/home/home_page.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();

  bool _isLoading = false;
  bool _isLogin = true;
  bool _obscurePassword = true;
  bool _envLoaded = false;

  late AnimationController _fadeController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _checkEnv();

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));

    _fadeController.forward();
    _slideController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _checkEnv() async {
    try {
      if (!dotenv.isInitialized) {
        await dotenv.load(fileName: 'assets/.env');
      }
      setState(() => _envLoaded = true);
    } catch (e) {
      _showErrorToast('App configuration error: $e');
    }
  }

  Future<PostgreSQLConnection> _connectToDB() async {
    if (!_envLoaded) throw Exception('Env not loaded');

    final conn = PostgreSQLConnection(
      dotenv.env['DB_HOST'] ?? 'localhost',
      int.parse(dotenv.env['DB_PORT'] ?? '5432'),
      dotenv.env['DB_NAME']!,
      username: dotenv.env['DB_USER'] ?? 'postgres',
      password: dotenv.env['DB_PASSWORD'] ?? '',
    );

    try {
      await conn.open().timeout(const Duration(seconds: 5));
      return conn;
    } catch (e) {
      throw Exception('Failed to connect to database: $e');
    }
  }

  Future<String> _login(String email, String password) async {
    try {
      final conn = await _connectToDB();
      final result = await conn.query(
        "SELECT id, name, password FROM users WHERE email = @email",
        substitutionValues: {'email': email},
      );
      await conn.close();

      if (result.isEmpty) return "Email not registered";

      final userId = result[0][0] as int;
      final name = result[0][1] as String;
      final storedHash = result[0][2] as String;
      final isValid = BCrypt.checkpw(password, storedHash);

      if (isValid) {
        return "Login successful!|$name|$userId";
      } else {
        return "Incorrect password";
      }
    } catch (e) {
      return "System error: ${e.toString().replaceAll('Exception:', '')}";
    }
  }

  Future<String> _register(String email, String password) async {
    try {
      if (!_envLoaded) return "App not configured properly";
      if (password.length < 6) return "Password must be at least 6 characters";

      final conn = await _connectToDB();
      final existing = await conn.query(
        "SELECT id FROM users WHERE email = @email",
        substitutionValues: {'email': email},
      );

      if (existing.isNotEmpty) {
        await conn.close();
        return "Email already registered";
      }

      final name = _nameController.text.trim();
      final hashedPassword = BCrypt.hashpw(password, BCrypt.gensalt());

      final result = await conn.query(
        "INSERT INTO users (name, email, password) VALUES (@name, @email, @password) RETURNING id",
        substitutionValues: {
          'name': name,
          'email': email,
          'password': hashedPassword,
        },
      );
      await conn.close();

      final userId = result[0][0] as int;
      return "Registration successful!|$name|$userId";
    } catch (e) {
      return "Registration error: ${e.toString().replaceAll('Exception:', '')}";
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_envLoaded) {
      _showInfoToast('Initializing app...');
      await _checkEnv();
      if (!_envLoaded) return;
    }

    setState(() => _isLoading = true);

    final rawResult = await (_isLogin
        ? _login(_emailController.text.trim(), _passwordController.text.trim())
        : _register(
            _emailController.text.trim(), _passwordController.text.trim()));

    if (!mounted) return;

    final parts = rawResult.split('|');
    final resultMsg = parts[0];
    final userName = parts.length > 1 ? parts[1] : 'Unknown User';
    final userId = parts.length > 2 ? int.tryParse(parts[2]) : 1;

    setState(() => _isLoading = false);

    if (resultMsg.contains("successful")) {
      _showSuccessToast(resultMsg.trim());
      await Future.delayed(const Duration(milliseconds: 500));

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) =>
              IdeasNavigationPage(
            userId: userId ?? 1,
            userName: userName,
          ),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return SlideTransition(
              position: animation.drive(
                Tween(begin: const Offset(1.0, 0.0), end: Offset.zero),
              ),
              child: child,
            );
          },
          transitionDuration: const Duration(milliseconds: 400),
        ),
      );
    } else {
      _showErrorToast(resultMsg.trim());
    }
  }

  void _toggleAuthMode() {
    setState(() {
      _isLogin = !_isLogin;
      _formKey.currentState?.reset();
    });
  }

  void _showSuccessToast(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: Colors.green,
      textColor: Colors.white,
      fontSize: 16.0,
    );
  }

  void _showErrorToast(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: Colors.red,
      textColor: Colors.white,
      fontSize: 16.0,
    );
  }

  void _showInfoToast(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: Colors.orange,
      textColor: Colors.white,
      fontSize: 16.0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 1024;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Container(
            width: double.infinity,
            constraints: BoxConstraints(
              minHeight: MediaQuery.of(context).size.height,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: isDesktop ? AppTheme.spacing3Xl : AppTheme.spacingLg,
              vertical: AppTheme.spacingXl,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  theme.colorScheme.primary.withValues(alpha: 0.05),
                  theme.colorScheme.secondary.withValues(alpha: 0.05),
                  theme.colorScheme.tertiary.withValues(alpha: 0.05),
                ],
              ),
            ),
            child: Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 480),
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildHeader(theme),
                        SizedBox(height: AppTheme.spacing2Xl),
                        _buildAuthCard(theme),
                        SizedBox(height: AppTheme.spacingLg),
                        _buildToggleButton(theme),
                        SizedBox(height: AppTheme.spacingLg),
                        TextButton.icon(
                          onPressed: () => _showBackConfirmation(context),
                          icon: Icon(Icons.arrow_back,
                              color: theme.colorScheme.primary),
                          label: Text(
                            'Back to Home',
                            style: TextStyle(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.colorScheme.primary,
                theme.colorScheme.secondary,
              ],
            ),
            borderRadius: BorderRadius.circular(AppTheme.radius2Xl),
            boxShadow: [
              BoxShadow(
                color: theme.colorScheme.primary.withValues(alpha: 0.3),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(
            Icons.lightbulb_rounded,
            size: 40,
            color: Colors.white,
          ),
        ),
        SizedBox(height: AppTheme.spacingLg),
        Text(
          'IdeasTracker',
          style: theme.textTheme.headlineLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: theme.colorScheme.primary,
          ),
        ),
        SizedBox(height: AppTheme.spacingSm),
        Text(
          _isLogin ? 'Welcome back!' : 'Create your account',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }

  Widget _buildAuthCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingXl),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radius2Xl),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!_isLogin) ...[
              _buildTextField(
                controller: _nameController,
                label: 'Full Name',
                hint: 'Enter your full name',
                icon: Icons.person_outline_rounded,
                validator: (value) =>
                    value?.isEmpty == true ? 'Name is required' : null,
              ),
              SizedBox(height: AppTheme.spacingLg),
            ],
            _buildTextField(
              controller: _emailController,
              label: 'Email Address',
              hint: 'Enter your email',
              icon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                if (value?.isEmpty == true) return 'Email is required';
                if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                    .hasMatch(value!)) {
                  return 'Please enter a valid email';
                }
                return null;
              },
            ),
            SizedBox(height: AppTheme.spacingLg),
            _buildTextField(
              controller: _passwordController,
              label: 'Password',
              hint: 'Enter your password',
              icon: Icons.lock_outline_rounded,
              obscureText: _obscurePassword,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
              validator: (value) {
                if (value?.isEmpty == true) return 'Password is required';
                if (!_isLogin && value!.length < 6) {
                  return 'Password must be at least 6 characters';
                }
                return null;
              },
            ),
            SizedBox(height: AppTheme.spacingXl),
            _buildSubmitButton(theme),
            if (_isLogin) ...[
              SizedBox(height: AppTheme.spacingLg),
              _buildForgotPasswordButton(theme),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    final theme = Theme.of(context);

    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      validator: validator,
      style: theme.textTheme.bodyLarge,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(
          icon,
          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
        ),
        suffixIcon: suffixIcon,
      ),
    );
  }

  Widget _buildSubmitButton(ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        boxShadow: _isLoading
            ? []
            : [
                BoxShadow(
                  color: theme.colorScheme.primary.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: ElevatedButton(
        onPressed: _isLoading ? null : _submit,
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingLg),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          ),
        ),
        child: _isLoading
            ? SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: theme.colorScheme.onPrimary,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _isLogin ? Icons.login_rounded : Icons.person_add_rounded,
                    size: 20,
                  ),
                  SizedBox(width: AppTheme.spacingSm),
                  Text(
                    _isLogin ? 'Sign In' : 'Create Account',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildForgotPasswordButton(ThemeData theme) {
    return TextButton(
      onPressed: () {
        _showInfoToast('Forgot password feature coming soon!');
      },
      child: Text(
        'Forgot your password?',
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildToggleButton(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingLg),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.1),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            _isLogin ? "Don't have an account?" : "Already have an account?",
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          SizedBox(width: AppTheme.spacingSm),
          TextButton(
            onPressed: _toggleAuthMode,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacingMd,
                vertical: AppTheme.spacingSm,
              ),
            ),
            child: Text(
              _isLogin ? 'Sign Up' : 'Sign In',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showBackConfirmation(BuildContext context) {
    final theme = Theme.of(context);

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          ),
          title: Row(
            children: [
              Icon(
                Icons.arrow_back,
                color: theme.colorScheme.primary,
                size: 24,
              ),
              const SizedBox(width: AppTheme.spacingSm),
              const Text('Go Back?'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Are you sure you want to go back to the home page?',
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: AppTheme.spacingSm),
              Text(
                'Any unsaved changes in the form will be lost.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(dialogContext);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const HomePage()),
                );
              },
              icon: const Icon(Icons.home, size: 18),
              label: const Text('Go to Home'),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
