import 'package:flutter/material.dart';

import '../../models/bus.dart';
import '../../services/admin_management_service.dart';
import '../../services/api_service.dart';
import '../../utils/app_routes.dart';

class EditBusScreen extends StatefulWidget {
  const EditBusScreen({super.key, this.busId, this.bus, this.adminService});

  final int? busId;
  final Bus? bus;

  /// Optional injected service (used by tests).
  final AdminManagementService? adminService;

  @override
  State<EditBusScreen> createState() => _EditBusScreenState();
}

class _EditBusScreenState extends State<EditBusScreen> {
  static const List<String> _statuses = ['active', 'inactive', 'maintenance'];
  static const Set<String> _knownErrorFields = {
    'registration_number',
    'capacity',
    'status',
  };

  late final AdminManagementService _service =
      widget.adminService ?? AdminManagementService();

  final _formKey = GlobalKey<FormState>();
  final _registrationNumberController = TextEditingController();
  final _capacityController = TextEditingController();

  String _selectedStatus = 'active';
  int? _resolvedBusId;
  bool _didInitialize = false;
  bool _isLoadingBus = false;
  bool _isSaving = false;
  String? _loadError;
  String? _errorMessage;
  Map<String, String> _fieldErrors = const <String, String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInitialize) return;
    _didInitialize = true;

    var bus = widget.bus;
    int? busId = widget.busId;

    if (bus == null && busId == null) {
      final arguments = ModalRoute.of(context)?.settings.arguments;

      if (arguments is Bus) {
        bus = arguments;
      } else if (arguments is int) {
        busId = arguments;
      } else if (arguments is String) {
        busId = int.tryParse(arguments);
      } else if (arguments is Map) {
        final argBus = arguments['bus'];
        if (argBus is Bus) {
          bus = argBus;
        }
        final rawId = arguments['busId'] ?? arguments['id'];
        if (rawId is int) {
          busId = rawId;
        } else if (rawId is String) {
          busId = int.tryParse(rawId);
        }
      }
    }

    if (bus != null) {
      _resolvedBusId = bus.id;
      _populateForm(bus);
      return;
    }

    if (busId != null && busId > 0) {
      _resolvedBusId = busId;
      _isLoadingBus = true;
      _fetchBus(busId);
      return;
    }

    _loadError =
        'No bus selected. Please return to the bus list and try again.';
  }

  @override
  void dispose() {
    _registrationNumberController.dispose();
    _capacityController.dispose();
    super.dispose();
  }

  void _populateForm(Bus bus) {
    _registrationNumberController.text = bus.registrationNumber;
    _capacityController.text = bus.capacity > 0 ? bus.capacity.toString() : '';
    _selectedStatus = _statuses.contains(bus.status) ? bus.status : 'active';
  }

  Future<void> _fetchBus(int id) async {
    try {
      final bus = await _service.fetchBus(id);
      if (!mounted) return;

      setState(() {
        _populateForm(bus);
        _isLoadingBus = false;
        _loadError = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;

      if (error.statusCode == 401 || error.statusCode == 403) {
        _redirectToLogin();
        return;
      }

      setState(() {
        _isLoadingBus = false;
        _loadError = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingBus = false;
        _loadError = 'Unable to load bus details. Please try again.';
      });
    }
  }

  void _retryLoadBus() {
    final busId = _resolvedBusId;
    if (busId == null) return;

    setState(() {
      _isLoadingBus = true;
      _loadError = null;
    });
    _fetchBus(busId);
  }

  void _clearServerErrors() {
    if (_errorMessage != null || _fieldErrors.isNotEmpty) {
      setState(() {
        _errorMessage = null;
        _fieldErrors = const <String, String>{};
      });
    }
  }

  String? _validateRegistrationNumber(String? value) {
    final registrationNumber = value?.trim() ?? '';
    if (registrationNumber.isEmpty) {
      return 'Registration number is required';
    }
    if (registrationNumber.length > 50) {
      return 'Registration number must not exceed 50 characters';
    }
    return null;
  }

  String? _validateCapacity(String? value) {
    final rawCapacity = value?.trim() ?? '';
    if (rawCapacity.isEmpty) {
      return 'Capacity is required';
    }

    final capacity = int.tryParse(rawCapacity);
    if (capacity == null) {
      return 'Capacity must be a whole number';
    }
    if (capacity < 1) {
      return 'Capacity must be at least 1 seat';
    }
    if (capacity > 100) {
      return 'Capacity must not exceed 100 seats';
    }
    return null;
  }

  Future<void> _saveChanges() async {
    if (_isSaving) return;

    final busId = _resolvedBusId;
    if (busId == null) {
      setState(() {
        _errorMessage = 'No bus selected. Please return to the bus list.';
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
      final bus = await _service.updateBus(
        busId,
        registrationNumber: _registrationNumberController.text.trim(),
        capacity: int.parse(_capacityController.text.trim()),
        status: _selectedStatus,
      );

      if (!mounted) return;

      setState(() {
        _isSaving = false;
        _populateForm(bus);
      });

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Bus "${bus.registrationNumber}" updated successfully.',
            ),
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
          ? 'Failed to update bus. Please try again.'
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
        _errorMessage = 'Failed to update bus. Please try again.';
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
      appBar: AppBar(title: const Text('Edit Bus')),
      body: SafeArea(child: _buildBody(context)),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoadingBus) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 14),
            Text('Loading bus details...'),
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
                'Unable to Load Bus',
                style: theme.textTheme.titleLarge?.copyWith(fontSize: 20),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(_loadError!, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              if (_resolvedBusId != null)
                ElevatedButton.icon(
                  onPressed: _retryLoadBus,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.maybePop(context),
                child: const Text('Back to Bus List'),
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

            Text(
              'Update the permitted bus details below.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _registrationNumberController,
              enabled: !isDisabled,
              decoration: InputDecoration(
                labelText: 'Registration Number*',
                prefixIcon: const Icon(Icons.label),
                border: const OutlineInputBorder(),
                errorText: _fieldErrors['registration_number'],
              ),
              validator: _validateRegistrationNumber,
              onChanged: (_) => _clearServerErrors(),
              textInputAction: TextInputAction.next,
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _capacityController,
              enabled: !isDisabled,
              decoration: InputDecoration(
                labelText: 'Bus Capacity*',
                prefixIcon: const Icon(Icons.people),
                border: const OutlineInputBorder(),
                errorText: _fieldErrors['capacity'],
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: false,
              ),
              validator: _validateCapacity,
              onChanged: (_) => _clearServerErrors(),
              textInputAction: TextInputAction.next,
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              value: _selectedStatus,
              decoration: InputDecoration(
                labelText: 'Bus Status*',
                prefixIcon: const Icon(Icons.directions_transit),
                border: const OutlineInputBorder(),
                errorText: _fieldErrors['status'],
              ),
              items: const [
                DropdownMenuItem(value: 'active', child: Text('Active')),
                DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
                DropdownMenuItem(
                  value: 'maintenance',
                  child: Text('Maintenance'),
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
                  return 'Please select a bus status';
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
