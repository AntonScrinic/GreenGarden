class AppStrings {
  AppStrings._();

  static const appName = 'GreenGarden';

  // Auth
  static const login = 'Login';
  static const register = 'Register';
  static const email = 'Email';
  static const password = 'Password';
  static const confirmPassword = 'Confirm password';
  static const noAccount = "Don't have an account? Register";
  static const hasAccount = 'Already have an account? Login';
  static const logout = 'Logout';

  // Plants
  static const myPlants = 'My Plants';
  static const newPlant = 'New Plant';
  static const editPlant = 'Edit Plant';
  static const plantName = 'Plant name';
  static const species = 'Species';
  static const wateringInterval = 'Watering interval (days)';
  static const addPhoto = 'Add photo';
  static const save = 'Save';
  static const delete = 'Delete';
  static const search = 'Search plants...';

  // Status chips
  static const needsWater = 'Needs water';
  static const watered = 'Watered';

  // Watering log
  static const wateringLog = 'Watering Log';
  static const markWatered = 'Mark as watered';
  static const note = 'Note (optional)';
  static const cancel = 'Cancel';

  // Reminders
  static const reminders = 'Reminders';

  // Profile
  static const profile = 'Profile';

  // Validation
  static const fieldRequired = 'This field is required';
  static const intervalMin = 'Interval must be at least 1 day';
  static const invalidEmail = 'Enter a valid email';
  static const passwordMin = 'Password must be at least 6 characters';
  static const passwordMismatch = 'Passwords do not match';
}

class AppConstants {
  AppConstants._();

  static const minWateringInterval = 1;
  static const minPasswordLength = 6;
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080',
  );
}
