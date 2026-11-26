/// Lightweight form validation helpers.
class Validators {
  Validators._();

  static final RegExp _email =
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static String? required(String? value, [String message = 'Required']) {
    if (value == null || value.trim().isEmpty) return message;
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return 'Email is required';
    if (!_email.hasMatch(value.trim())) return 'Enter a valid email address';
    return null;
  }

  static String? password(String? value, {int min = 4}) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < min) {
      return 'At least $min characters';
    }
    return null;
  }

  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) return 'Phone is required';
    if (!RegExp(r'^[+\d][\d\s-]{7,14}$').hasMatch(value.trim())) {
      return 'Enter a valid phone number';
    }
    return null;
  }

  static String? match(String? a, String? b,
      [String message = 'Passwords do not match']) {
    if (a != b) return message;
    return null;
  }
}
