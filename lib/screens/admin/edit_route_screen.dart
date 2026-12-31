import 'package:flutter/material.dart';

import '../../models/bus_route.dart';
import '../../services/admin_management_service.dart';
import '../../services/api_service.dart';
import '../../utils/app_routes.dart';
import '../../utils/route_validators.dart';

class EditRouteScreen extends StatefulWidget {
  const EditRouteScreen({
    super.key,
    this.routeId,
    this.route,
    this.adminService,
  });

  final int? routeId;
  final BusRoute? route;

  /// Optional injected service (used by tests).
  final AdminManagementService? adminService;

  @override
  State<EditRouteScreen> createState() => _EditRouteScreenState();
}

class _EditRouteScreenState extends State<EditRouteScreen> {
  static const Set<String> _knownErrorFields = {
    'route_name',
    'route_code',
    'start_location',
    'end_location',
    'description',
    'status',
  };

  late final AdminManagementService _service =
      widget.adminService ?? AdminManagementService();

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _codeController = TextEditingController();
  final _startController = TextEditingController();
  final _endController = TextEditingController();
  final _descriptionController = TextEditingController();

  String _selectedStatus = 'active';
  int? _resolvedRouteId;
  bool _didInitialize = false;
  bool _isLoadingRoute = false;
  bool _isSaving = false;
  String? _loadError;
  String? _errorMessage;
  Map<String, String> _fieldErrors = const <String, String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInitialize) return;
    _didInitialize = true;

    var route = widget.route;
    int? routeId = widget.routeId;

    if (route == null && routeId == null) {
      final arguments = ModalRoute.of(context)?.settings.arguments;

      if (arguments is BusRoute) {
        route = arguments;
      } else if (arguments is int) {
        routeId = arguments;
      } else if (arguments is String) {
        routeId = int.tryParse(arguments);
      } else if (arguments is Map) {
        final argRoute = arguments['route'];
        if (argRoute is BusRoute) {
          route = argRoute;
        }
        final rawId = arguments['routeId'] ?? arguments['id'];
        if (rawId is int) {
          routeId = rawId;
        } else if (rawId is String) {
          routeId = int.tryParse(rawId);
        }
      }
    }

    if (route != null) {
      _resolvedRouteId = route.id;
      _populateForm(route);
      return;
    }

    if (routeId != null && routeId > 0) {
      _resolvedRouteId = routeId;
      _isLoadingRoute = true;
      _fetchRoute(routeId);
      return;
    }

    _loadError =
        'No route selected. Please return to the route list and try again.';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _startController.dispose();
    _endController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _populateForm(BusRoute route) {
    _nameController.text = route.routeName;
    _codeController.text = route.routeCode;
    _startController.text = route.startLocation;
    _endController.text = route.endLocation;
    _descriptionController.text = route.description ?? '';
    _selectedStatus = route.isActive ? 'active' : 'inactive';
  }

  Future<void> _fetchRoute(int id) async {
    try {
      final route = await _service.fetchRoute(id);
      if (!mounted) return;

      setState(() {
        _populateForm(route);
        _isLoadingRoute = false;
        _loadError = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;

      if (error.statusCode == 401 || error.statusCode == 403) {
        _redirectToLogin();
        return;
      }

      setState(() {
        _isLoadingRoute = false;
        _loadError = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingRoute = false;
        _loadError = 'Unable to load route details. Please try again.';
      });
    }
  }

  void _retryLoadRoute() {
    final routeId = _resolvedRouteId;
    if (routeId == null) return;

    setState(() {
      _isLoadingRoute = true;
      _loadError = null;
    });
    _fetchRoute(routeId);
  }

  void _clearServerErrors() {
    if (_errorMessage != null || _fieldErrors.isNotEmpty) {
      setState(() {
        _errorMessage = null;
        _fieldErrors = const <String, String>{};
      });
    }
  }

  String? _validateDestination(String? value) {
    final destination = value?.trim() ?? '';
    if (destination.isEmpty) {
      return 'Destination is required';
    }
    if (destination.length > 150) {
      return 'Destination must not exceed 150 characters';
    }
    if (destination.toLowerCase() ==
        _startController.text.trim().toLowerCase()) {
      return 'Destination must be different from starting point';
    }
    return null;
  }

  Future<void> _saveChanges() async {
    if (_isSaving) return;

    final routeId = _resolvedRouteId;
    if (routeId == null) {
      setState(() {
        _errorMessage = 'No route selected. Please return to the route list.';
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
      final route = await _service.updateRoute(
        routeId,
        routeName: _nameController.text.trim(),
        routeCode: _codeController.text.trim(),
        startLocation: _startController.text.trim(),
        endLocation: _endController.text.trim(),
        description: _descriptionController.text.trim(),
        status: _selectedStatus,
      );

      if (!mounted) return;

      setState(() {
        _isSaving = false;
        _populateForm(route);
      });

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Route "${route.routeLabel}" updated successfully.'),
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
          ? 'Failed to update route. Please try again.'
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
        _errorMessage = 'Failed to update route. Please try again.';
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
      appBar: AppBar(title: const Text('Edit Route')),
      body: SafeArea(child: _buildBody(context)),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoadingRoute) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 14),
            Text('Loading route details...'),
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
                'Unable to Load Route',
                style: theme.textTheme.titleLarge?.copyWith(fontSize: 20),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(_loadError!, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              if (_resolvedRouteId != null)
                ElevatedButton.icon(
                  onPressed: _retryLoadRoute,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.maybePop(context),
                child: const Text('Back to Route List'),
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
              'Update route information and active status below.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _nameController,
              enabled: !isDisabled,
              decoration: InputDecoration(
                labelText: 'Route Name*',
                prefixIcon: const Icon(Icons.route_outlined),
                border: const OutlineInputBorder(),
                errorText: _fieldErrors['route_name'],
              ),
              validator: RouteValidators.validateRouteName,
              onChanged: (_) => _clearServerErrors(),
              textInputAction: TextInputAction.next,
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _codeController,
              enabled: !isDisabled,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: 'Route Code*',
                prefixIcon: const Icon(Icons.confirmation_number_outlined),
                border: const OutlineInputBorder(),
                errorText: _fieldErrors['route_code'],
              ),
              validator: RouteValidators.validateRouteCode,
              onChanged: (_) => _clearServerErrors(),
              textInputAction: TextInputAction.next,
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _startController,
              enabled: !isDisabled,
              decoration: InputDecoration(
                labelText: 'Starting Point*',
                prefixIcon: const Icon(Icons.trip_origin),
                border: const OutlineInputBorder(),
                errorText: _fieldErrors['start_location'],
              ),
              validator: (value) => RouteValidators.validateRouteLocation(
                value,
                fieldName: 'Starting point',
              ),
              onChanged: (_) => _clearServerErrors(),
              textInputAction: TextInputAction.next,
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _endController,
              enabled: !isDisabled,
              decoration: InputDecoration(
                labelText: 'Destination*',
                prefixIcon: const Icon(Icons.location_on_outlined),
                border: const OutlineInputBorder(),
                errorText: _fieldErrors['end_location'],
              ),
              validator: _validateDestination,
              onChanged: (_) => _clearServerErrors(),
              textInputAction: TextInputAction.next,
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _descriptionController,
              enabled: !isDisabled,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Description (Optional)',
                prefixIcon: const Icon(Icons.notes_outlined),
                border: const OutlineInputBorder(),
                errorText: _fieldErrors['description'],
              ),
              validator: RouteValidators.validateRouteDescription,
              onChanged: (_) => _clearServerErrors(),
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              value: _selectedStatus,
              decoration: InputDecoration(
                labelText: 'Route Status*',
                prefixIcon: const Icon(Icons.toggle_on_outlined),
                border: const OutlineInputBorder(),
                errorText: _fieldErrors['status'],
              ),
              items: const [
                DropdownMenuItem(value: 'active', child: Text('Active')),
                DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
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
                  return 'Please select a route status';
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
