/// Reusable form field validators with precompiled regular expressions.
class Validators {
  const Validators._();

  static final RegExp _nameRegex = RegExp(r"^[\p{L}\s.'-]+$", unicode: true);
  static final RegExp _nameContentRegex = RegExp(r'\p{L}', unicode: true);
  static final RegExp _githubRegex = RegExp(
    r'^https?:\/\/(www\.)?github\.com\/[a-zA-Z0-9](?:[a-zA-Z0-9]|-(?=[a-zA-Z0-9])){0,38}\/?$',
  );
  static final RegExp _linkedInRegex = RegExp(
    r'^https?:\/\/(www\.)?linkedin\.com\/in\/[a-zA-Z0-9-]+\/?$',
  );
  static final RegExp _lowercaseRegex = RegExp(r'[a-z]');
  static final RegExp _uppercaseRegex = RegExp(r'[A-Z]');
  static final RegExp _digitRegex = RegExp(r'[0-9]');
  static final RegExp _specialCharRegex = RegExp(r'[!@#$%^&*(),.?":{}|<>]');
  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// Validates that a required field is not null or blank.
  static String? requiredField(
    String? value, {
    String fieldName = 'This field',
  }) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  /// Validates a name allowing Unicode letters, spaces, periods, hyphens, and apostrophes.
  static String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Name is required';
    }
    final trimmed = value.trim();
    if (!_nameRegex.hasMatch(trimmed) || !_nameContentRegex.hasMatch(trimmed)) {
      return 'Please enter a valid name';
    }
    return null;
  }

  /// Validates a GitHub profile URL format.
  static String? validateGithub(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'GitHub profile is required';
    }
    if (!_githubRegex.hasMatch(value.trim())) {
      return 'Enter a valid GitHub profile URL';
    }
    return null;
  }

  /// Validates a LinkedIn profile URL format.
  static String? validateLinkedIn(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'LinkedIn profile is required';
    }
    if (!_linkedInRegex.hasMatch(value.trim())) {
      return 'Enter a valid LinkedIn profile URL';
    }
    return null;
  }

  /// Validates password complexity (length, lowercase, uppercase, number, special character).
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 8) {
      return 'Password must be at least 8 characters';
    }
    if (!_lowercaseRegex.hasMatch(value)) {
      return 'Password must contain at least one lowercase letter';
    }
    if (!_uppercaseRegex.hasMatch(value)) {
      return 'Password must contain at least one uppercase letter';
    }
    if (!_digitRegex.hasMatch(value)) {
      return 'Password must contain at least one number';
    }
    if (!_specialCharRegex.hasMatch(value)) {
      return 'Password must contain at least one special character';
    }
    return null;
  }

  /// Validates that a password field is not empty on a login screen.
  static String? validateLoginPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    return null;
  }

  /// Validates that a token field is not empty.
  static String? validateToken(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Token cannot be empty';
    }
    return null;
  }

  /// Validates that a string is a correctly formatted email address.
  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email is required';
    }
    if (!_emailRegex.hasMatch(value.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }
}
