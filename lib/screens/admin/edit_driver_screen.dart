import 'package:flutter/material.dart';

import '../../models/driver.dart';
import '../../services/admin_management_service.dart';
import '../../services/api_service.dart';
import '../../utils/app_routes.dart';
import '../../utils/validators.dart';

class EditDriverScreen extends StatefulWidget {
  const EditDriverScreen({
    super.key,
    this.driverId,
    this.driver,
    this.adminService,
  });

  final int? driverId;
  final Driver? driver;

  /// Optional injected service (used by tests).
  final AdminManagementService? adminService;

  @override
  State<EditDriverScreen> createState() => _EditDriverScreenState();
}

class _EditDriverScreenState extends State<EditDriverScreen> {
  static const Set<String> _knownErrorFields = {
    'name',
    'phone',
    'email',
    'license_number',
    'license_expiry',
    'experience_years',
    'status',
  };

  late final AdminManagementService _service =
      widget.adminService ?? AdminManagementService();

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _licenseNumberController = TextEditingController();
  final _licenseExpiryController = TextEditingController();
  final _experienceController = TextEditingController();

  String _selectedStatus = 'available';
  String _driverCode = '';
  int? _resolvedDriverId;
  bool _didInitialize = false;
  bool _isLoadingDriver = false;
  bool _isSaving = false;
  String? _loadError;
  String? _errorMessage;
  Map<String, String> _fieldErrors = const <String, String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInitialize) return;
    _didInitialize = true;

    var driver = widget.driver;
    int? driverId = widget.driverId;

    if (driver == null && driverId == null) {
      final arguments = ModalRoute.of(context)?.settings.arguments;

      if (arguments is Driver) {
        driver = arguments;
      } else if (arguments is int) {
        driverId = arguments;
      } else if (arguments is String) {
        driverId = int.tryParse(arguments);
      } else if (arguments is Map) {
        final argDriver = arguments['driver'];
        if (argDriver is Driver) {
          driver = argDriver;
        }
        final rawId = arguments['driverId'] ?? arguments['id'];
        if (rawId is int) {
          driverId = rawId;
        } else if (rawId is String) {
          driverId = int.tryParse(rawId);
        }
      }
    }

    if (driver != null) {
      _resolvedDriverId = driver.id;
      _populateForm(driver);
      return;
    }

    if (driverId != null && driverId > 0) {
      _resolvedDriverId = driverId;
      _isLoadingDriver = true;
      _fetchDriver(driverId);
      return;
    }

    _loadError =
        'No driver selected. Please return to the driver list and try again.';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _licenseNumberController.dispose();
    _licenseExpiryController.dispose();
    _experienceController.dispose();
    super.dispose();
  }

  void _populateForm(Driver driver) {
    _nameController.text = driver.name;
    _phoneController.text = driver.phone ?? '';
    _emailController.text = driver.email ?? '';
    _licenseNumberController.text = driver.licenseNumber;
    _licenseExpiryController.text = driver.licenseExpiry ?? '';
    _experienceController.text = driver.experienceYears.toString();
    _driverCode = driver.driverCode;
    _selectedStatus =
        const [
          'available',
          'assigned',
          'inactive',
          'unavailable',
        ].contains(driver.status)
        ? driver.status
        : 'available';
  }

  Future<void> _fetchDriver(int id) async {
    try {
      final driver = await _service.fetchDriver(id);
      if (!mounted) return;

      setState(() {
        _populateForm(driver);
        _isLoadingDriver = false;
        _loadError = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;

      if (error.statusCode == 401 || error.statusCode == 403) {
        _redirectToLogin();
        return;
      }

      setState(() {
        _isLoadingDriver = false;
        _loadError = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingDriver = false;
        _loadError = 'Unable to load driver details. Please try again.';
      });
    }
  }

  void _retryLoadDriver() {
    final driverId = _resolvedDriverId;
    if (driverId == null) return;

    setState(() {
      _isLoadingDriver = true;
      _loadError = null;
    });
    _fetchDriver(driverId);
  }

  void _clearServerErrors() {
    if (_errorMessage != null || _fieldErrors.isNotEmpty) {
      setState(() {
        _errorMessage = null;
        _fieldErrors = const <String, String>{};
      });
    }
  }

  String? _validateLicenseNumber(String? value) {
    final licenseNumber = value?.trim() ?? '';
    if (licenseNumber.isEmpty) {
      return 'License number is required';
    }
    if (licenseNumber.length > 100) {
      return 'License number must not exceed 100 characters';
    }
    return null;
  }

  String? _validateLicenseExpiry(String? value) {
    final expiry = value?.trim() ?? '';
    if (expiry.isEmpty) {
      return 'License expiry date is required';
    }
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(expiry) ||
        DateTime.tryParse(expiry) == null) {
      return 'Use a valid date in YYYY-MM-DD format';
    }
    return null;
  }

  String? _validateExperience(String? value) {
    final rawExperience = value?.trim() ?? '';
    if (rawExperience.isEmpty) {
      return null;
    }

    final experience = int.tryParse(rawExperience);
    if (experience == null) {
      return 'Experience must be a whole number';
    }
    if (experience < 0) {
      return 'Experience cannot be negative';
    }
    if (experience > 60) {
      return 'Experience must not exceed 60 years';
    }
    return null;
  }

  Future<void> _pickLicenseExpiry() async {
    final now = DateTime.now();
    final parsedExpiry = DateTime.tryParse(
      _licenseExpiryController.text.trim(),
    );
    final initialDate =
        parsedExpiry ?? DateTime(now.year + 1, now.month, now.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1900),
      lastDate: DateTime(now.year + 30, 12, 31),
    );

    if (picked == null || !mounted) return;

    setState(() {
      _licenseExpiryController.text =
          '${picked.year.toString().padLeft(4, '0')}-'
          '${picked.month.toString().padLeft(2, '0')}-'
          '${picked.day.toString().padLeft(2, '0')}';
    });
    _clearServerErrors();
  }

  Future<void> _saveChanges() async {
    if (_isSaving) return;

    final driverId = _resolvedDriverId;
    if (driverId == null) {
      setState(() {
        _errorMessage = 'No driver selected. Please return to the driver list.';
      });
      return;
    }

    FocusScope.of(context).unfocus();
    _clearServerErrors();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final driver = await _service.updateDriver(
        driverId,
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        email: _emailController.text.trim(),
        licenseNumber: _licenseNumberController.text.trim(),
        licenseExpiry: _licenseExpiryController.text.trim(),
        experienceYears: int.tryParse(_experienceController.text.trim()) ?? 0,
        status: _selectedStatus,
      );

      if (!mounted) return;

      setState(() {
        _isSaving = false;
        _populateForm(driver);
      });

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Driver "${driver.name}" updated successfully.'),
          ),
        );

      Navigator.maybePop(context, true);
    } on ApiException catch (error) {
      if (!mounted) return;

      if (error.statusCode == 401 || error.statusCode == 403) {
        _redirectToLogin();
        return;
      }

      final fieldErrors = <String, String>{
        for (final entry in error.fieldErrors.entries)
          if (entry.value.isNotEmpty) entry.key: entry.value.join(' '),
      };
      final otherMessages = fieldErrors.entries
          .where((entry) => !_knownErrorFields.contains(entry.key))
          .map((entry) => entry.value)
          .join(' ');
      final baseMessage = error.message.trim().isEmpty
          ? 'Failed to update driver. Please try again.'
          : error.message;

      setState(() {
        _isSaving = false;
        _fieldErrors = fieldErrors;
        _errorMessage = otherMessages.isEmpty
            ? baseMessage
            : '$baseMessage $otherMessages';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = 'Failed to update driver. Please try again.';
      });
    }
  }

  void _redirectToLogin() {
    if (!mounted) return;

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    navigator.pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Session expired. Please log in again.')),
      );
  }

  void _cancel() {
    Navigator.maybePop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Driver')),
      body: SafeArea(child: _buildBody(context)),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoadingDriver) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 14),
            Text('Loading driver details...'),
          ],
        ),
      );
    }

    if (_loadError != null) {
      final theme = Theme.of(context);

      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline,
                size: 56,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                'Unable to Load Driver',
                style: theme.textTheme.titleLarge?.copyWith(fontSize: 20),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(_loadError!, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              if (_resolvedDriverId != null)
                ElevatedButton.icon(
                  onPressed: _retryLoadDriver,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.maybePop(context),
                child: const Text('Back to Driver List'),
              ),
            ],
          ),
        ),
      );
    }

    return _buildForm(context);
  }

  Widget _buildForm(BuildContext context) {
    final theme = Theme.of(context);
    final isDisabled = _isSaving;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_errorMessage != null) ...[
              _buildErrorMessage(theme, _errorMessage!),
              const SizedBox(height: 16),
            ],

            if (_driverCode.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Driver Code: $_driverCode (read-only)',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              const SizedBox(height: 16),
            ],

            TextFormField(
              controller: _nameController,
              enabled: !isDisabled,
              decoration: InputDecoration(
                labelText: 'Driver Name*',
                prefixIcon: const Icon(Icons.person_outline),
                border: const OutlineInputBorder(),
                errorText: _fieldErrors['name'],
              ),
              validator: Validators.validateName,
              onChanged: (_) => _clearServerErrors(),
              textInputAction: TextInputAction.next,
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _phoneController,
              enabled: !isDisabled,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Phone Number*',
                prefixIcon: const Icon(Icons.phone_outlined),
                border: const OutlineInputBorder(),
                errorText: _fieldErrors['phone'],
              ),
              validator: Validators.validatePhone,
              onChanged: (_) => _clearServerErrors(),
              textInputAction: TextInputAction.next,
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _emailController,
              enabled: !isDisabled,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: 'Email Address*',
                prefixIcon: const Icon(Icons.email_outlined),
                border: const OutlineInputBorder(),
                errorText: _fieldErrors['email'],
              ),
              validator: Validators.validateEmail,
              onChanged: (_) => _clearServerErrors(),
              textInputAction: TextInputAction.next,
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _licenseNumberController,
              enabled: !isDisabled,
              decoration: InputDecoration(
                labelText: 'License Number*',
                prefixIcon: const Icon(Icons.credit_card_outlined),
                border: const OutlineInputBorder(),
                errorText: _fieldErrors['license_number'],
              ),
              validator: _validateLicenseNumber,
              onChanged: (_) => _clearServerErrors(),
              textInputAction: TextInputAction.next,
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _licenseExpiryController,
              enabled: !isDisabled,
              decoration: InputDecoration(
                labelText: 'License Expiry*',
                hintText: 'YYYY-MM-DD',
                prefixIcon: const Icon(Icons.event_outlined),
                suffixIcon: IconButton(
                  tooltip: 'Select license expiry date',
                  icon: const Icon(Icons.calendar_month_outlined),
                  onPressed: isDisabled ? null : _pickLicenseExpiry,
                ),
                border: const OutlineInputBorder(),
                errorText: _fieldErrors['license_expiry'],
              ),
              validator: _validateLicenseExpiry,
              onChanged: (_) => _clearServerErrors(),
              textInputAction: TextInputAction.next,
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _experienceController,
              enabled: !isDisabled,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: false,
              ),
              decoration: InputDecoration(
                labelText: 'Experience (Years)',
                prefixIcon: const Icon(Icons.workspace_premium_outlined),
                border: const OutlineInputBorder(),
                errorText: _fieldErrors['experience_years'],
              ),
              validator: _validateExperience,
              onChanged: (_) => _clearServerErrors(),
              textInputAction: TextInputAction.next,
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              value: _selectedStatus,
              decoration: InputDecoration(
                labelText: 'Driver Status*',
                prefixIcon: const Icon(Icons.verified_user_outlined),
                border: const OutlineInputBorder(),
                errorText: _fieldErrors['status'],
              ),
              items: const [
                DropdownMenuItem(value: 'available', child: Text('Available')),
                DropdownMenuItem(value: 'assigned', child: Text('Assigned')),
                DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
                DropdownMenuItem(
                  value: 'unavailable',
                  child: Text('Unavailable'),
                ),
              ],
              onChanged: isDisabled
                  ? null
                  : (String? newValue) {
                      if (newValue == null) return;
                      setState(() {
                        _selectedStatus = newValue;
                      });
                      _clearServerErrors();
                    },
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please select a driver status';
                }
                return null;
              },
            ),

            const SizedBox(height: 24),

            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: isDisabled ? null : _saveChanges,
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: theme.colorScheme.primary.withValues(
                    alpha: 0.55,
                  ),
                  disabledForegroundColor: Colors.white,
                ),
                child: isDisabled
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor: AlwaysStoppedAnimation(Colors.white),
                        ),
                      )
                    : const Text('Save Changes'),
              ),
            ),

            const SizedBox(height: 12),

            SizedBox(
              height: 50,
              child: OutlinedButton(
                onPressed: isDisabled ? null : _cancel,
                child: const Text('Cancel'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorMessage(ThemeData theme, String message) {
    final color = theme.colorScheme.error;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
