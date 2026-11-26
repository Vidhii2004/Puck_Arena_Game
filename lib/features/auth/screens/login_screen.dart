import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:puckarena/core/services/auth_service.dart';
import 'package:puckarena/core/widgets/game_back_button.dart';
import 'package:puckarena/features/home/screens/home_screen.dart';

enum AuthMode { login, signup, forgotPassword }

class LoginScreen extends StatefulWidget {
  final AuthMode initialMode;
  final VoidCallback? onLoggedIn;
  final String? initialIdentifier;
  final String? successMessage;

  const LoginScreen({
    super.key,
    this.initialMode = AuthMode.login,
    this.onLoggedIn,
    this.initialIdentifier,
    this.successMessage,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late AuthMode _currentMode;

  // Login Controllers
  late final TextEditingController _identifierController;
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  // Sign Up Controllers
  final _signupUsernameController = TextEditingController();
  final _signupEmailController = TextEditingController();
  final _signupPasswordController = TextEditingController();
  final _signupConfirmPasswordController = TextEditingController();
  bool _signupObscurePassword = true;
  bool _signupObscureConfirmPassword = true;

  // Forgot Password Controller
  final _forgotEmailController = TextEditingController();

  bool _isLoading = false;
  bool _isGoogleLoading = false;
  String? _errorMessage;
  String? _successMessage;

  TextStyle get _fieldTextStyle => GoogleFonts.jersey25(
    fontSize: 14,
    color: const Color(0xFF582605),
    letterSpacing: 1.2,
  );

  TextStyle get _hintTextStyle => GoogleFonts.jersey25(
    fontSize: 14,
    color: const Color(0xFF582605),
    letterSpacing: 1.2,
  );

  @override
  void initState() {
    super.initState();
    _currentMode = widget.initialMode;
    _identifierController = TextEditingController(
      text: widget.initialIdentifier ?? '',
    );
    _successMessage = widget.successMessage;
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    _signupUsernameController.dispose();
    _signupEmailController.dispose();
    _signupPasswordController.dispose();
    _signupConfirmPasswordController.dispose();
    _forgotEmailController.dispose();
    super.dispose();
  }

  void _switchMode(AuthMode mode) {
    HapticFeedback.lightImpact();
    FocusScope.of(context).unfocus();
    setState(() {
      _currentMode = mode;
      _errorMessage = null;
      _successMessage = null;
      _isLoading = false;
      _isGoogleLoading = false;
    });
  }

  void _clearFeedback() {
    if (_errorMessage != null || _successMessage != null) {
      setState(() {
        _errorMessage = null;
        _successMessage = null;
      });
    }
  }

  void _showError(String message) {
    setState(() {
      _isLoading = false;
      _isGoogleLoading = false;
      _errorMessage = message;
    });
  }

  String _friendlyAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'INVALID EMAIL FORMAT.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'INCORRECT USERNAME / EMAIL OR PASSWORD.';
      case 'email-already-in-use':
        return 'AN ACCOUNT WITH THIS EMAIL ALREADY EXISTS.';
      case 'weak-password':
        return 'PASSWORD MUST BE AT LEAST 6 CHARACTERS.';
      case 'user-disabled':
        return 'THIS ACCOUNT HAS BEEN DISABLED.';
      case 'too-many-requests':
        return 'TOO MANY ATTEMPTS. TRY AGAIN LATER.';
      case 'network-request-failed':
        return 'NETWORK ERROR. PLEASE CHECK CONNECTION.';
      case 'popup-closed-by-user':
        return 'GOOGLE SIGN-IN CANCELLED.';
      default:
        return (e.message ?? 'AUTHENTICATION FAILED. PLEASE TRY AGAIN.')
            .toUpperCase();
    }
  }

  void _navigateHome() {
    if (widget.onLoggedIn != null) {
      widget.onLoggedIn!();
      return;
    }
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
  }

  // LOGIN HANDLERS
  Future<void> _handleLogin() async {
    if (_isLoading || _isGoogleLoading) return;

    final identifier = _identifierController.text.trim();
    final password = _passwordController.text;

    if (identifier.isEmpty) {
      _showError('PLEASE ENTER USERNAME OR EMAIL');
      return;
    }
    if (identifier.length < 3) {
      _showError('USERNAME OR EMAIL MUST BE AT LEAST 3 CHARACTERS');
      return;
    }
    if (password.isEmpty) {
      _showError('PLEASE ENTER YOUR PASSWORD');
      return;
    }
    if (password.length < 6) {
      _showError('PASSWORD MUST BE AT LEAST 6 CHARACTERS');
      return;
    }

    HapticFeedback.lightImpact();
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await AuthService.logInWithUsernameOrEmail(
        identifier: identifier,
        password: password,
      );
      if (!mounted) return;
      _navigateHome();
    } on FirebaseAuthException catch (e) {
      _showError(_friendlyAuthError(e));
    } catch (e) {
      _showError('LOGIN FAILED. PLEASE TRY AGAIN.');
    }
  }

  Future<void> _handleGoogleLogin() async {
    if (_isLoading || _isGoogleLoading) return;

    HapticFeedback.lightImpact();
    FocusScope.of(context).unfocus();
    setState(() {
      _isGoogleLoading = true;
      _errorMessage = null;
    });

    try {
      await AuthService.signInWithGoogle();
      if (!mounted) return;
      _navigateHome();
    } on FirebaseAuthException catch (e) {
      _showError(_friendlyAuthError(e));
    } catch (e) {
      _showError('GOOGLE SIGN IN FAILED. PLEASE TRY AGAIN.');
    }
  }

  // SIGN UP HANDLER
  Future<void> _handleSignUp() async {
    if (_isLoading || _isGoogleLoading) return;

    final username = _signupUsernameController.text.trim();
    final email = _signupEmailController.text.trim();
    final password = _signupPasswordController.text;
    final confirmPassword = _signupConfirmPasswordController.text;

    if (username.isEmpty) {
      _showError('PLEASE ENTER A USERNAME');
      return;
    }
    if (username.length < 3) {
      _showError('USERNAME MUST BE AT LEAST 3 CHARACTERS');
      return;
    }
    if (username.length > 16) {
      _showError('USERNAME CANNOT EXCEED 16 CHARACTERS');
      return;
    }
    final usernameRegex = RegExp(r'^[a-zA-Z0-9_]+$');
    if (!usernameRegex.hasMatch(username)) {
      _showError('USERNAME CAN ONLY CONTAIN LETTERS, NUMBERS & _');
      return;
    }

    if (email.isEmpty) {
      _showError('PLEASE ENTER AN EMAIL ADDRESS');
      return;
    }
    final emailRegex = RegExp(r'^[\w\.-]+@[\w\.-]+\.\w{2,}$');
    if (!emailRegex.hasMatch(email)) {
      _showError('PLEASE ENTER A VALID EMAIL ADDRESS');
      return;
    }

    if (password.isEmpty) {
      _showError('PLEASE ENTER A PASSWORD');
      return;
    }
    if (password.length < 6) {
      _showError('PASSWORD MUST BE AT LEAST 6 CHARACTERS');
      return;
    }
    if (confirmPassword.isEmpty) {
      _showError('PLEASE CONFIRM YOUR PASSWORD');
      return;
    }
    if (password != confirmPassword) {
      _showError('PASSWORDS DO NOT MATCH');
      return;
    }

    HapticFeedback.lightImpact();
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await AuthService.signUpWithEmail(
        username: username,
        email: email,
        password: password,
      );
      await AuthService.signOut();

      if (!mounted) return;
      setState(() {
        _currentMode = AuthMode.login;
        _identifierController.text = username;
        _passwordController.clear();
        _isLoading = false;
        _errorMessage = null;
        _successMessage = 'ACCOUNT CREATED! PLEASE LOG IN.';
      });
    } on FirebaseAuthException catch (e) {
      _showError(_friendlyAuthError(e));
    } catch (e) {
      _showError('SIGN UP FAILED. PLEASE TRY AGAIN.');
    }
  }

  // FORGOT PASSWORD HANDLER
  Future<void> _handleResetPassword() async {
    if (_isLoading) return;

    final email = _forgotEmailController.text.trim();
    if (email.isEmpty) {
      _showError('PLEASE ENTER YOUR EMAIL ADDRESS');
      return;
    }
    final emailRegex = RegExp(r'^[\w\.-]+@[\w\.-]+\.\w{2,}$');
    if (!emailRegex.hasMatch(email)) {
      _showError('PLEASE ENTER A VALID EMAIL ADDRESS');
      return;
    }

    HapticFeedback.lightImpact();
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      await AuthService.sendPasswordReset(email);
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = null;
        _successMessage = 'RESET LINK SENT! CHECK YOUR INBOX.';
      });
    } on FirebaseAuthException catch (e) {
      _showError(_friendlyAuthError(e));
    } catch (e) {
      _showError('FAILED TO SEND RESET LINK. PLEASE TRY AGAIN.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.of(context).size;
    final double frameWidth = (screenSize.width * 0.92).clamp(320.0, 360.0);
    final double frameHeight = _currentMode == AuthMode.signup
        ? (screenSize.height * 0.88).clamp(580.0, 630.0)
        : (screenSize.height * 0.78).clamp(530.0, 570.0);

    final String bannerTitle = switch (_currentMode) {
      AuthMode.login => 'LOG IN',
      AuthMode.signup => 'SIGN UP',
      AuthMode.forgotPassword => 'FORGOT',
    };

    return PopScope(
      canPop: _currentMode == AuthMode.login,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_currentMode != AuthMode.login) {
          _switchMode(AuthMode.login);
        }
      },
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // 1. Fullscreen Background image
            Positioned.fill(
              child: RepaintBoundary(
                child: Image.asset(
                  'assets/images/bgimage.png',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      Container(color: const Color(0xFF1E1510)),
                ),
              ),
            ),
            Positioned.fill(
              child: const RepaintBoundary(
                child: ColoredBox(color: Color(0x2E000000)),
              ),
            ),

            // 2. Center Card containing Form Content
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    physics: const ClampingScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: SizedBox(
                            width: frameWidth,
                            height: frameHeight,
                            child: Stack(
                              clipBehavior: Clip.none,
                              alignment: Alignment.topCenter,
                              children: [
                                // Wooden frame card
                                Positioned(
                                  top: 55,
                                  left: 0,
                                  right: 0,
                                  bottom: 0,
                                  child: RepaintBoundary(
                                    child: Image.asset(
                                      'assets/images/create.png',
                                      fit: BoxFit.fill,
                                      errorBuilder: (_, __, ___) => Container(
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF7E2B5),
                                          borderRadius: BorderRadius.circular(
                                            22,
                                          ),
                                          border: Border.all(
                                            color: const Color(0xFF7E3E0E),
                                            width: 8,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                // Crown Header Banner with exact Figma Gold Text & Shadows
                                Positioned(
                                  top: 30,
                                  child: RepaintBoundary(
                                    child: _buildHeaderBanner(bannerTitle),
                                  ),
                                ),

                                // Content cleanly positioned inside Parchment area with smooth cross-fade
                                Positioned(
                                  top: 118,
                                  bottom: 52,
                                  left: 48,
                                  right: 40,
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 220),
                                    transitionBuilder: (child, animation) =>
                                        FadeTransition(
                                          opacity: animation,
                                          child: child,
                                        ),
                                    child: KeyedSubtree(
                                      key: ValueKey(_currentMode),
                                      child: SingleChildScrollView(
                                        physics: const ClampingScrollPhysics(),
                                        child: _buildCurrentModeContent(),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Top-left Circular Back Button (placed on top of the Stack so taps are not intercepted)
            if (_currentMode != AuthMode.login || Navigator.canPop(context))
              Positioned(
                top: MediaQuery.paddingOf(context).top + 10,
                left: 14,
                child: GameCircleBackButton(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    if (_currentMode != AuthMode.login) {
                      _switchMode(AuthMode.login);
                    } else {
                      Navigator.of(context).maybePop();
                    }
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentModeContent() {
    switch (_currentMode) {
      case AuthMode.login:
        return _buildLoginView();
      case AuthMode.signup:
        return _buildSignUpView();
      case AuthMode.forgotPassword:
        return _buildForgotPasswordView();
    }
  }

  // 1. LOGIN VIEW
  Widget _buildLoginView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildFeedbackBanners(),

        // Field 1: USERNAME / EMAIL
        _buildInputField(
          controller: _identifierController,
          hint: 'USERNAME / EMAIL',
          iconAsset: _identifierController.text.contains('@')
              ? 'assets/images/email_icon.png'
              : 'assets/images/Vector (25).png',
          iconWidth: 19,
          iconHeight: 19,
          onChanged: (_) {
            _clearFeedback();
            setState(() {});
          },
        ),
        const SizedBox(height: 10),

        // Field 2: PASSWORD
        _buildInputField(
          controller: _passwordController,
          hint: 'PASSWORD',
          iconAsset: 'assets/images/Vector (22).png',
          iconWidth: 15,
          iconHeight: 19,
          obscureText: _obscurePassword,
          onChanged: (_) => _clearFeedback(),
          suffixIcon: GestureDetector(
            onTap: () => setState(() => _obscurePassword = !_obscurePassword),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Icon(
                _obscurePassword
                    ? Icons.visibility_rounded
                    : Icons.visibility_off_rounded,
                color: const Color(0xFF4A2810),
                size: 18,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),

        // FORGET PASSWORD? (Aligned Right -> Opens in SAME screen)
        Align(
          alignment: Alignment.centerRight,
          child: GestureDetector(
            onTap: () {
              if (_identifierController.text.contains('@')) {
                _forgotEmailController.text = _identifierController.text.trim();
              }
              _switchMode(AuthMode.forgotPassword);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
              child: Text(
                'FORGET PASSWORD?',
                style: GoogleFonts.jersey25(
                  fontSize: 13,
                  color: const Color(0xFF5A381E),
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Button: LOG IN
        _buildGreenButton(
          label: 'LOG IN',
          isLoading: _isLoading,
          onTap: _handleLogin,
        ),
        const SizedBox(height: 6),

        // Divider: OR
        Text(
          'OR',
          style: GoogleFonts.jersey25(
            fontSize: 16,
            color: const Color(0xFF5A381E),
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 6),

        // Button: LOG IN WITH GOOGLE
        _buildGoogleButton(
          label: 'LOG IN WITH GOOGLE',
          isLoading: _isGoogleLoading,
          onTap: _handleGoogleLogin,
        ),
        const SizedBox(height: 12),

        // Footer: DON'T HAVE AN ACCOUNT? SIGN UP (Opens in SAME screen)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "DON'T HAVE AN ACCOUNT? ",
              style: GoogleFonts.jersey25(
                fontSize: 13.5,
                color: const Color(0xFF5A381E),
                letterSpacing: 0.5,
              ),
            ),
            GestureDetector(
              onTap: () => _switchMode(AuthMode.signup),
              child: Text(
                'SIGN UP',
                style: GoogleFonts.jersey25(
                  fontSize: 13.5,
                  color: const Color(0xFF582605),
                  letterSpacing: 0.5,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // 2. SIGN UP VIEW
  Widget _buildSignUpView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildFeedbackBanners(),

        // Field 1: USERNAME
        _buildInputField(
          controller: _signupUsernameController,
          hint: 'USERNAME',
          iconAsset: 'assets/images/Vector (25).png',
          iconWidth: 19,
          iconHeight: 19,
          onChanged: (_) => _clearFeedback(),
        ),
        const SizedBox(height: 7),

        // Field 2: EMAIL
        _buildInputField(
          controller: _signupEmailController,
          hint: 'EMAIL ADDRESS',
          iconAsset: 'assets/images/email_icon.png',
          iconWidth: 19,
          iconHeight: 18,
          onChanged: (_) => _clearFeedback(),
        ),
        const SizedBox(height: 7),

        // Field 3: PASSWORD
        _buildInputField(
          controller: _signupPasswordController,
          hint: 'PASSWORD',
          iconAsset: 'assets/images/Vector (22).png',
          iconWidth: 15,
          iconHeight: 19,
          obscureText: _signupObscurePassword,
          onChanged: (_) => _clearFeedback(),
          suffixIcon: GestureDetector(
            onTap: () => setState(
              () => _signupObscurePassword = !_signupObscurePassword,
            ),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Icon(
                _signupObscurePassword
                    ? Icons.visibility_rounded
                    : Icons.visibility_off_rounded,
                color: const Color(0xFF4A2810),
                size: 18,
              ),
            ),
          ),
        ),
        const SizedBox(height: 7),

        // Field 4: CONFIRM PASSWORD
        _buildInputField(
          controller: _signupConfirmPasswordController,
          hint: 'CONFIRM PASSWORD',
          iconAsset: 'assets/images/Vector (22).png',
          iconWidth: 15,
          iconHeight: 19,
          obscureText: _signupObscureConfirmPassword,
          onChanged: (_) => _clearFeedback(),
          suffixIcon: GestureDetector(
            onTap: () => setState(
              () => _signupObscureConfirmPassword =
                  !_signupObscureConfirmPassword,
            ),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Icon(
                _signupObscureConfirmPassword
                    ? Icons.visibility_rounded
                    : Icons.visibility_off_rounded,
                color: const Color(0xFF4A2810),
                size: 18,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Button: SIGN UP
        _buildGreenButton(
          label: 'SIGN UP',
          isLoading: _isLoading,
          onTap: _handleSignUp,
        ),
        const SizedBox(height: 5),

        // Divider: OR
        Text(
          'OR',
          style: GoogleFonts.jersey25(
            fontSize: 16,
            color: const Color(0xFF5A381E),
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 5),

        // Button: SIGN UP WITH GOOGLE
        _buildGoogleButton(
          label: 'SIGN UP WITH GOOGLE',
          isLoading: _isGoogleLoading,
          onTap: _handleGoogleLogin,
        ),
        const SizedBox(height: 8),

        // Footer: ALREADY HAVE AN ACCOUNT? LOG IN (Opens in SAME screen)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'ALREADY HAVE AN ACCOUNT? ',
              style: GoogleFonts.jersey25(
                fontSize: 13.5,
                color: const Color(0xFF5A381E),
                letterSpacing: 0.5,
              ),
            ),
            GestureDetector(
              onTap: () => _switchMode(AuthMode.login),
              child: Text(
                'LOG IN',
                style: GoogleFonts.jersey25(
                  fontSize: 13.5,
                  color: const Color(0xFF582605),
                  letterSpacing: 0.5,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // 3. FORGOT PASSWORD VIEW
  Widget _buildForgotPasswordView() {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildFeedbackBanners(),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Text(
              'ENTER YOUR REGISTERED EMAIL ADDRESS TO RECEIVE A PASSWORD RESET LINK.',
              textAlign: TextAlign.center,
              style: GoogleFonts.jersey25(
                fontSize: 15,
                color: const Color(0xFF4A2810),
                letterSpacing: 0.8,
                height: 1.3,
              ),
            ),
          ),
          const SizedBox(height: 20),

          // EMAIL INPUT FIELD
          _buildInputField(
            controller: _forgotEmailController,
            hint: 'EMAIL ADDRESS',
            iconAsset: 'assets/images/email_icon.png',
            iconWidth: 19,
            iconHeight: 18,
            onChanged: (_) => _clearFeedback(),
          ),
          const SizedBox(height: 24),

          // Button: SEND RESET LINK
          _buildGreenButton(
            label: 'SEND RESET LINK',
            isLoading: _isLoading,
            onTap: _handleResetPassword,
            width: 175,
          ),
          const SizedBox(height: 22),

          // Footer: BACK TO LOG IN (Opens in SAME screen)
          GestureDetector(
            onTap: () => _switchMode(AuthMode.login),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
              child: Text(
                'BACK TO LOG IN',
                style: GoogleFonts.jersey25(
                  fontSize: 15,
                  color: const Color(0xFF582605),
                  letterSpacing: 1.0,
                  decoration: TextDecoration.underline,
                  decorationColor: const Color(0xFF582605),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeedbackBanners() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_successMessage != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: const Color(0x332E7D32),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF2E7D32), width: 1),
            ),
            child: Text(
              _successMessage!,
              textAlign: TextAlign.center,
              style: GoogleFonts.jersey25(
                color: const Color(0xFF1B5E20),
                fontSize: 13,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
        if (_errorMessage != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: const Color(0x33FF0000),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFD32F2F), width: 1),
            ),
            child: Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: GoogleFonts.jersey25(
                color: const Color(0xFFB71C1C),
                fontSize: 13,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// Crown Header Banner with exact Figma Gold Text, Lilita One Typography & Dual Shadow
  Widget _buildHeaderBanner(String title) {
    return SizedBox(
      width: 274,
      height: 145,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Image.asset(
            'assets/images/goldencrown.png',
            width: 274,
            height: 145,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 15),
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.lilitaOne(
                fontSize: 34,
                color: const Color(0xFFF1C42B),
                letterSpacing: 2.0,
                shadows: const [
                  Shadow(
                    color: Colors.black87,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                  Shadow(
                    color: Color(0xFF5A2A00),
                    blurRadius: 1,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String hint,
    required String iconAsset,
    double iconWidth = 19,
    double iconHeight = 19,
    bool obscureText = false,
    Widget? suffixIcon,
    ValueChanged<String>? onChanged,
  }) {
    return RepaintBoundary(
      child: Container(
        height: 42,
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7EA),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFDEC39D), width: 2.0),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          children: [
            Image.asset(
              iconAsset,
              width: iconWidth,
              height: iconHeight,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.person_rounded,
                size: 18,
                color: Color(0xFF4A2810),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: controller,
                obscureText: obscureText,
                onChanged: onChanged,
                cursorColor: const Color(0xFF4A2810),
                style: _fieldTextStyle,
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: _hintTextStyle,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            if (suffixIcon != null) suffixIcon,
          ],
        ),
      ),
    );
  }

  Widget _buildGreenButton({
    required String label,
    required bool isLoading,
    required VoidCallback onTap,
    double? width,
  }) {
    final double buttonWidth = width ?? (label.length > 10 ? 175.0 : 135.0);
    return Center(
      child: GestureDetector(
        onTap: isLoading ? null : onTap,
        child: Container(
          width: buttonWidth,
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage('assets/images/option_green_bg.png'),
              fit: BoxFit.fill,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2.2,
                  ),
                )
              : Text(
                  label,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.jersey25(
                    fontSize: label.length > 12 ? 18 : 20,
                    color: Colors.white,
                    letterSpacing: 1.1,
                    shadows: const [
                      Shadow(
                        color: Colors.black45,
                        blurRadius: 2,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildGoogleButton({
    required String label,
    required bool isLoading,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        height: 42,
        width: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7EA),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFDEC39D), width: 2.0),
        ),
        child: isLoading
            ? const Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Color(0xFF4A2810),
                  ),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/images/Group 259.png',
                    width: 20,
                    height: 21,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    label,
                    style: GoogleFonts.jersey25(
                      fontSize: 16,
                      color: const Color(0xFF4A2810),
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
