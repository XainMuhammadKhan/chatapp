import 'package:flutter/material.dart';
import '../utils/colors.dart';
import '../utils/images.dart';
import '../Services/auth_service.dart';
import '../utils/snackbar.dart';
import '../utils/navigation.dart';
import 'login_screen.dart';
import 'home_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({Key? key}) : super(key: key);

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _emailCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscurePass = true;
  bool _obscureConfirm = true;
  bool _agreeToTerms = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final password = _passCtrl.text;
    final confirm = _confirmCtrl.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty || confirm.isEmpty) {
      showAppSnackbar(
        context: context,
        type: SnackbarType.error,
        description: 'Please fill all fields',
      );
      return;
    }
    if (password != confirm) {
      showAppSnackbar(
        context: context,
        type: SnackbarType.error,
        description: 'Passwords do not match',
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    final result = await AuthMethod().signUpUser(
      email: email,
      password: password,
      name: name,
    );

    Navigator.of(context).pop();

    if (result == 'success') {
      showAppSnackbar(
        context: context,
        type: SnackbarType.success,
        description: 'Account created successfully',
      );
      navigateWithFadeReplacement(context, const HomeScreen());
    } else {
      showAppSnackbar(
        context: context,
        type: SnackbarType.error,
        description: result,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headerFraction = 0.30;
    final formHeight = size.height * (1 - headerFraction) + 28;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Gradient header ──────────────────────────────────
              Container(
                width: double.infinity,
                height: size.height * 0.30,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppColors.whatsAppLight, AppColors.whatsAppMid],
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 70, left: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Container(
                      //   width: 38,
                      //   height: 38,
                      //   decoration: BoxDecoration(
                      //     color: Colors.white.withOpacity(0.28),
                      //     shape: BoxShape.circle,
                      //   ),
                      //   // child: IconButton(
                      //   //   padding: EdgeInsets.zero,
                      //   //   onPressed: () => Navigator.of(context).pop(),
                      //   //   icon: const Icon(
                      //   //     Icons.arrow_back,
                      //   //     color: Colors.white,
                      //   //     size: 18,
                      //   //   ),
                      //   // ),
                      // ),
                      const Spacer(),
                      const Text(
                        'Create Account',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Please enter your email & password to access\nyour account.',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13.5,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Form (rounded white area overlapping header) ──
              Transform.translate(
                offset: const Offset(0, -28),
                child: Container(
                  width: double.infinity,
                  constraints: BoxConstraints(minHeight: formHeight),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.surfaceDark : AppColors.surface,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(28),
                      topRight: Radius.circular(28),
                    ),
                    boxShadow: isDark
                        ? [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, -2),
                            ),
                          ]
                        : [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.06),
                              blurRadius: 12,
                              offset: const Offset(0, -3),
                            ),
                          ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel(context, 'Full name'),
                        const SizedBox(height: 8),
                        _buildTextField(
                          context: context,
                          controller: _nameCtrl,
                          hint: 'Your full name',
                          keyboardType: TextInputType.name,
                        ),
                        const SizedBox(height: 18),

                        _buildLabel(context, 'Email Address'),
                        const SizedBox(height: 8),
                        _buildTextField(
                          context: context,
                          controller: _emailCtrl,
                          hint: 'hello@company.com',
                          keyboardType: TextInputType.emailAddress,
                          suffixIcon: const Icon(
                            Icons.check_circle,
                            color: AppColors.whatsAppMid,
                            size: 22,
                          ),
                        ),
                        const SizedBox(height: 18),

                        _buildLabel(context, 'Password'),
                        const SizedBox(height: 8),
                        _buildTextField(
                          context: context,
                          controller: _passCtrl,
                          hint: '••••••••',
                          obscure: _obscurePass,
                          suffixIcon: GestureDetector(
                            onTap: () =>
                                setState(() => _obscurePass = !_obscurePass),
                            child: Icon(
                              _obscurePass
                                  ? Icons.remove_red_eye_outlined
                                  : Icons.visibility_off_outlined,
                              color: isDark
                                  ? Colors.white38
                                  : Colors.grey.shade400,
                              size: 22,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        _buildLabel(context, 'Confirm Password'),
                        const SizedBox(height: 8),
                        _buildTextField(
                          context: context,
                          controller: _confirmCtrl,
                          hint: '••••••••',
                          obscure: _obscureConfirm,
                          suffixIcon: GestureDetector(
                            onTap: () => setState(
                              () => _obscureConfirm = !_obscureConfirm,
                            ),
                            child: Icon(
                              _obscureConfirm
                                  ? Icons.remove_red_eye_outlined
                                  : Icons.visibility_off_outlined,
                              color: isDark
                                  ? Colors.white38
                                  : Colors.grey.shade400,
                              size: 22,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Terms checkbox — FIX: use Expanded to prevent overflow
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 22,
                              height: 22,
                              child: Checkbox(
                                value: _agreeToTerms,
                                onChanged: (v) =>
                                    setState(() => _agreeToTerms = v ?? false),
                                activeColor: AppColors.whatsAppMid,
                                checkColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                side: BorderSide(
                                  color: isDark
                                      ? Colors.white38
                                      : Colors.grey.shade400,
                                ),
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: RichText(
                                text: TextSpan(
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: isDark
                                        ? AppColors.textOnDark.withOpacity(0.6)
                                        : const Color(0xFF888888),
                                  ),
                                  children: [
                                    const TextSpan(text: 'I agree to Winkle '),
                                    TextSpan(
                                      text: 'Public Agreement Terms',
                                      style: TextStyle(
                                        color: AppColors.whatsAppMid,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const TextSpan(text: ' & '),
                                    TextSpan(
                                      text: 'Privacy Policy',
                                      style: TextStyle(
                                        color: AppColors.whatsAppMid,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),

                        // Continue
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _agreeToTerms ? () => _register() : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.whatsAppMid,
                              disabledBackgroundColor: AppColors.whatsAppMid
                                  .withOpacity(0.35),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(28),
                              ),
                            ),
                            child: const Text(
                              'Continue',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        _buildSocialButton(
                          context: context,
                          label: 'Continue With Google',
                          iconWidget: Image.asset(
                            Images.google,
                            width: 20,
                            height: 20,
                          ),
                          onPressed: _signInWithGoogle,
                        ),
                        const SizedBox(height: 24),

                        Center(
                          child: GestureDetector(
                            onTap: () => navigateWithFadeReplacement(
                              context,
                              const LoginScreen(),
                            ),
                            child: RichText(
                              text: TextSpan(
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: isDark
                                      ? AppColors.textOnDark.withOpacity(0.6)
                                      : const Color(0xFF888888),
                                ),
                                children: [
                                  const TextSpan(
                                    text: 'Already have an account? ',
                                  ),
                                  TextSpan(
                                    text: 'Login',
                                    style: TextStyle(
                                      color: AppColors.whatsAppMid,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(BuildContext context, String text) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Text(
      text,
      style: TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: isDark ? AppColors.textOnDark : AppColors.textPrimary,
      ),
    );
  }

  Widget _buildTextField({
    required BuildContext context,
    required TextEditingController controller,
    String? hint,
    bool obscure = false,
    TextInputType keyboardType = TextInputType.text,
    Widget? suffixIcon,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fillColor = isDark ? AppColors.surfaceDark : AppColors.surface;

    return Container(
      decoration: BoxDecoration(
        color: fillColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: isDark
            ? [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboardType,
        style: TextStyle(
          fontSize: 14,
          color: isDark ? AppColors.textOnDark : AppColors.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            color: isDark ? Colors.white24 : Colors.grey.shade400,
            fontSize: 14,
          ),
          suffixIcon: suffixIcon != null
              ? Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: suffixIcon,
                )
              : null,
          suffixIconConstraints: const BoxConstraints(
            minWidth: 44,
            minHeight: 44,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: AppColors.whatsAppMid,
              width: 1.5,
            ),
          ),
          filled: true,
          fillColor: fillColor,
        ),
      ),
    );
  }

  Future<void> _signInWithGoogle() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    final result = await AuthMethod().signInWithGoogle();
    Navigator.of(context).pop();

    if (result == 'success') {
      showAppSnackbar(
        context: context,
        type: SnackbarType.success,
        description: 'Signed in with Google',
      );
      navigateWithFadeReplacement(context, const HomeScreen());
    } else if (result == 'cancelled') {
      // user cancelled
    } else {
      showAppSnackbar(
        context: context,
        type: SnackbarType.error,
        description: result,
      );
    }
  }

  Widget _buildSocialButton({
    required BuildContext context,
    required String label,
    String? iconUrl,
    Widget? iconWidget,
    required VoidCallback onPressed,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surface,
          side: BorderSide(
            color: isDark ? Colors.white12 : Colors.grey.shade200,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          elevation: isDark ? 0 : 1,
          shadowColor: Colors.black12,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (iconUrl != null)
              Image.network(iconUrl, width: 20, height: 20)
            else if (iconWidget != null)
              iconWidget,
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: isDark ? AppColors.textOnDark : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
