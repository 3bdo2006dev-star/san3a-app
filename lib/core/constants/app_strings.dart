/// Centralized user-facing strings for SAN3A.
abstract final class AppStrings {
  static const String appName = 'SAN3A';
  static const String appTagline = 'Trusted home services, on demand';

  // Onboarding
  static const String skip = 'Skip';
  static const String next = 'Next';
  static const String getStarted = 'Get Started';

  // Login
  static const String loginTitle = 'Welcome back';
  static const String loginSubtitle = 'Log in to book trusted craftsmen near you';
  static const String emailOrPhone = 'Email or phone';
  static const String emailOrPhoneHint = 'name@example.com or 01xxxxxxxxx';
  static const String password = 'Password';
  static const String passwordHint = 'Enter your password';
  static const String forgotPassword = 'Forgot password?';
  static const String forgotPasswordSoon =
      'Password reset will be available soon';
  static const String login = 'Log In';
  static const String noAccount = "Don't have an account?";
  static const String signUp = 'Sign Up';

  // Register & Provider Verification
  static const String registerTitle = 'Create account';
  static const String registerSubtitle =
      'Join SAN3A as a customer or a verified craftsman';
  static const String iAmA = 'I am a';
  static const String customer = 'Customer';
  static const String customerDesc = 'I need home services';
  static const String provider = 'Service Provider';
  static const String providerDesc = 'I offer my skills';
  static const String fullName = 'Full name';
  static const String fullNameHint = 'e.g. Ahmed Mohamed';
  static const String email = 'Email';
  static const String emailHint = 'name@example.com';
  static const String phone = 'Phone number';
  static const String phoneHint = '01xxxxxxxxx';
  static const String confirmPassword = 'Confirm password';
  static const String confirmPasswordHint = 'Re-enter your password';
  static const String nationalId = 'National ID (14 digits)';
  static const String nationalIdHint = 'e.g. 29901011234567';
  static const String agreeTerms =
      'I agree to the Terms of Service and Privacy Policy';
  static const String termsRequired = 'Please accept the terms to continue';
  static const String verificationRequired =
      'Please capture ID Front, ID Back, and Live Selfie to verify identity';
  static const String createAccount = 'Create Account';
  static const String haveAccount = 'Already have an account?';
  static const String registerSuccess = 'Account created successfully';

  // Validation
  static const String requiredField = 'This field is required';
  static const String invalidEmail = 'Enter a valid email address';
  static const String invalidPhone =
      'Enter a valid Egyptian mobile number (11 digits)';
  static const String invalidEmailOrPhone =
      'Enter a valid email or mobile number';
  static const String invalidNationalId =
      'Enter a valid 14-digit Egyptian National ID';
  static const String shortPassword = 'Password must be at least 8 characters';
  static const String weakPassword =
      'Password must contain letters and numbers';
  static const String passwordsDontMatch = 'Passwords do not match';
  static const String shortName = 'Name must be at least 3 characters';

  // Shell & Account
  static const String welcome = 'Welcome';
  static const String logout = 'Log out';
}
