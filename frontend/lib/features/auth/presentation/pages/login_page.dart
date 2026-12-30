import 'package:flutter/material.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/theme_scope.dart';
import '../controllers/login_controller.dart';
import '../widgets/login_branding_panel.dart';

/// Authentication screen for students (default) or instructors/TAs.
class LoginPage extends StatefulWidget {
  final bool isInstructor;

  const LoginPage({super.key, this.isInstructor = false});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late final TextEditingController _idController;
  late final TextEditingController _passwordController;
  final _controller = LoginController();
  bool _isArabic = false;

  @override
  void initState() {
    super.initState();
    _idController = TextEditingController(
      text: widget.isInstructor ? 'inst1' : '2026001',
    );
    _passwordController = TextEditingController(
      text: widget.isInstructor ? 'Instructor123!' : 'Student123!',
    );
  }

  @override
  void dispose() {
    _idController.dispose();
    _passwordController.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final result = await _controller.submit(
      nationalId: _idController.text,
      password: _passwordController.text,
      expectedRole: widget.isInstructor ? 'instructor' : 'student',
    );
    if (!mounted || result == null) return;
    AppRouter.replaceWithHomeForRole(
      context,
      token: result.token,
      user: result.user,
    );
  }

  void _switchLoginPortal() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => LoginPage(isInstructor: !widget.isInstructor),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeScope = ECUThemeScope.of(context);
    final isArabic = _isArabic;
    final isDark = themeScope.isDark;
    final backgroundStart = isDark
        ? const Color(0xFF2A070A)
        : const Color(0xFFF7F3F3);
    final backgroundEnd = isDark
        ? const Color(0xFF12090B)
        : const Color(0xFFFFFFFF);
    final textColor = isDark ? Colors.white : const Color(0xFF1F2933);
    final mutedColor = isDark
        ? const Color(0xFFAAA0A2)
        : const Color(0xFF667085);
    final fieldFill = isDark
        ? const Color(0xFF1A1416).withValues(alpha: 0.72)
        : Colors.white;
    final fieldBorder = isDark
        ? const Color(0xFF5A3035)
        : const Color(0xFFD8DADD);

    return Scaffold(
      backgroundColor: backgroundStart,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [backgroundStart, backgroundEnd],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth <= 720;
              final horizontalPadding = compact ? 24.0 : 52.0;
              final content = ListenableBuilder(
                listenable: _controller,
                builder: (context, _) => Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontalPadding,
                    vertical: compact ? 52 : 36,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        widget.isInstructor
                            ? (isArabic ? 'بوابة المعيدين' : 'TA Portal')
                            : (isArabic ? 'مرحباً بعودتك' : 'Welcome Back'),
                        style: TextStyle(
                          color: textColor,
                          fontSize: compact ? 40 : 34,
                          height: 1.05,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        widget.isInstructor
                            ? (isArabic
                                  ? 'تسجيل دخول المعيدين'
                                  : 'Sign in as Teaching Assistant (TA)')
                            : (isArabic
                                  ? 'يرجى تسجيل الدخول إلى حسابك'
                                  : 'Please sign in to your account'),
                        style: TextStyle(color: mutedColor, fontSize: 18),
                      ),
                      const SizedBox(height: 34),
                      Text(
                        widget.isInstructor
                            ? (isArabic ? 'كود المعيد' : 'TA ID')
                            : (isArabic ? 'رقم الطالب' : 'Student ID'),
                        style: TextStyle(
                          color: textColor,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _idController,
                        keyboardType: widget.isInstructor
                            ? TextInputType.text
                            : TextInputType.number,
                        style: TextStyle(color: textColor, fontSize: 18),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: fieldFill,
                          prefixIcon: Icon(
                            Icons.person_outline,
                            color: mutedColor,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide(color: fieldBorder),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide(color: fieldBorder),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: const BorderSide(
                              color: Color(0xFFFF5961),
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Text(
                        isArabic ? 'كلمة المرور' : 'Password',
                        style: TextStyle(
                          color: textColor,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _passwordController,
                        obscureText: _controller.obscurePassword,
                        style: TextStyle(color: textColor, fontSize: 18),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: fieldFill,
                          prefixIcon: Icon(
                            Icons.lock_outline,
                            color: mutedColor,
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _controller.obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: mutedColor,
                            ),
                            onPressed: _controller.togglePasswordVisibility,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide(color: fieldBorder),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide(color: fieldBorder),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: const BorderSide(
                              color: Color(0xFFFF5961),
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                      if (_controller.error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _controller.error!,
                          style: TextStyle(
                            color: isDark
                                ? const Color(0xFFFF8A8A)
                                : const Color(0xFFB4232C),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 32),
                      SizedBox(
                        height: 68,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color.fromARGB(
                              255,
                              248,
                              63,
                              72,
                            ),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          onPressed: _controller.loading ? null : _handleSubmit,
                          child: _controller.loading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.login, size: 25),
                                    SizedBox(width: compact ? 35 : 16),
                                    Text(
                                      isArabic ? 'تسجيل الدخول' : 'Sign In',
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                      const SizedBox(height: 26),
                      Row(
                        children: [
                          Container(
                            height: 54,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF1A1416)
                                  : const Color(0xFFF0ECEC),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isDark
                                    ? const Color(0xFF5A3035)
                                    : const Color(0xFFD8DADD),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _LanguageOption(
                                  label: 'EN',
                                  selected: !isArabic,
                                  onTap: () {
                                    if (isArabic) {
                                      setState(() => _isArabic = false);
                                    }
                                  },
                                ),
                                const SizedBox(width: 2),
                                _LanguageOption(
                                  label: 'عربي',
                                  selected: isArabic,
                                  onTap: () {
                                    if (!isArabic) {
                                      setState(() => _isArabic = true);
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: () => themeScope.setDarkMode(false),
                            icon: const Icon(Icons.wb_sunny_outlined),
                            color: mutedColor,
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            style: IconButton.styleFrom(
                              backgroundColor: isDark
                                  ? const Color(0xFFFF5961)
                                  : const Color(0xFFE9E6E6),
                            ),
                            onPressed: () => themeScope.setDarkMode(true),
                            icon: const Icon(Icons.nightlight_round),
                            color: isDark ? Colors.white : mutedColor,
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      TextButton.icon(
                        onPressed: _switchLoginPortal,
                        icon: Icon(
                          widget.isInstructor
                              ? Icons.school_outlined
                              : Icons.admin_panel_settings_outlined,
                        ),
                        label: Text(
                          widget.isInstructor
                              ? (isArabic
                                    ? 'العودة لتسجيل دخول الطالب'
                                    : 'Student Login →')
                              : (isArabic
                                    ? 'تسجيل دخول المعيد →'
                                    : 'TA Login →'),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'EGYPTIAN CHINESE UNIVERSITY',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: mutedColor,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                ),
              );

              return SingleChildScrollView(
                padding: EdgeInsets.all(compact ? 0 : 20),
                child: compact
                    ? content
                    : Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: 960,
                            minHeight: 620,
                          ),
                          child: Card(
                            clipBehavior: Clip.antiAlias,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                            color: backgroundStart,
                            child: Row(
                              children: [
                                const Expanded(
                                  flex: 5,
                                  child: LoginBrandingPanel(),
                                ),
                                Expanded(flex: 4, child: content),
                              ],
                            ),
                          ),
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

class _LanguageOption extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LanguageOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFFF5961) : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 46),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  color: selected
                      ? Colors.white
                      : Theme.of(context).colorScheme.onSurface,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
