import 'package:flutter/material.dart';

import '../../models/bus_route.dart';
import '../../services/admin_management_service.dart';
import '../../services/api_service.dart';
import '../../utils/app_routes.dart';
import '../../utils/route_validators.dart';

class AddStopScreen extends StatefulWidget {
  const AddStopScreen({
    super.key,
    this.route,
    this.routeId,
    this.routeName,
    this.nextStopOrder,
    this.adminService,
  });

  final BusRoute? route;
  final int? routeId;
  final String? routeName;
  final int? nextStopOrder;

  /// Optional injected service (used by tests).
  final AdminManagementService? adminService;

  @override
  State<AddStopScreen> createState() => _AddStopScreenState();
}

class _AddStopScreenState extends State<AddStopScreen> {
  static const Set<String> _knownErrorFields = {
    'stop_name',
    'location',
    'stop_order',
    'pickup_available',
    'drop_available',
    'arrival_time',
  };

  late final AdminManagementService _service =
      widget.adminService ?? AdminManagementService();

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _locationController = TextEditingController();
  final _orderController = TextEditingController();

  bool _pickupAvailable = true;
  bool _dropAvailable = true;
  int? _resolvedRouteId;
  String _resolvedRouteName = '';
  bool _didInitialize = false;
  bool _isLoading = false;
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
    String routeName = widget.routeName?.trim() ?? '';
    int? nextOrder = widget.nextStopOrder;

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
        final argName = arguments['routeName'];
        if (argName is String && argName.trim().isNotEmpty) {
          routeName = argName.trim();
        }
        final rawNextOrder =
            arguments['nextOrder'] ?? arguments['nextStopOrder'];
        if (rawNextOrder is int) {
          nextOrder = rawNextOrder;
        }
      }
    }

    if (route != null) {
      _resolvedRouteId = route.id;
      _resolvedRouteName = route.routeLabel;
    } else if (routeId != null && routeId > 0) {
      _resolvedRouteId = routeId;
      _resolvedRouteName = routeName.isEmpty ? 'Route #$routeId' : routeName;
    } else {
      _loadError =
          'No route selected. Please return to the route list and try again.';
    }

    _orderController.text = '${nextOrder ?? 1}';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _orderController.dispose();
    super.dispose();
  }

  void _clearServerErrors() {
    if (_errorMessage != null || _fieldErrors.isNotEmpty) {
      setState(() {
        _errorMessage = null;
        _fieldErrors = const <String, String>{};
      });
    }
  }

  Future<void> _saveStop() async {
    if (_isLoading) return;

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
      _isLoading = true;
    });

    try {
      final stop = await _service.createRouteStop(
        routeId,
        stopName: _nameController.text.trim(),
        location: _locationController.text.trim(),
        stopOrder: int.parse(_orderController.text.trim()),
        pickupAvailable: _pickupAvailable,
        dropAvailable: _dropAvailable,
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Stop "${stop.stopName}" added successfully.'),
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
          ? 'Failed to add stop. Please try again.'
          : error.message;

      setState(() {
        _isLoading = false;
        _fieldErrors = fieldErrors;
        _errorMessage = otherMessages.isEmpty
            ? baseMessage
            : '$baseMessage $otherMessages';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to add stop. Please try again.';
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
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Stop'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(child: _buildBody(context, theme)),
    );
  }

  Widget _buildBody(BuildContext context, ThemeData theme) {
    if (_loadError != null) {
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
                'Unable to Add Stop',
                style: theme.textTheme.titleLarge?.copyWith(fontSize: 20),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(_loadError!, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              TextButton(
                onPressed: () => Navigator.maybePop(context),
                child: const Text('Back to Route Stops'),
              ),
            ],
          ),
        ),
      );
    }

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

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.route_outlined, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Route: $_resolvedRouteName',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _nameController,
              enabled: !_isLoading,
              decoration: InputDecoration(
                labelText: 'Stop Name*',
                hintText: 'e.g. Vijayawada Bus Stand',
                prefixIcon: const Icon(Icons.place_outlined),
                border: const OutlineInputBorder(),
                errorText: _fieldErrors['stop_name'],
              ),
              validator: RouteValidators.validateStopName,
              onChanged: (_) => _clearServerErrors(),
              textInputAction: TextInputAction.next,
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _locationController,
              enabled: !_isLoading,
              decoration: InputDecoration(
                labelText: 'Stop Location / Address*',
                hintText: 'e.g. Pandit Nehru Bus Station, Vijayawada',
                prefixIcon: const Icon(Icons.location_on_outlined),
                border: const OutlineInputBorder(),
                errorText: _fieldErrors['location'],
              ),
              validator: RouteValidators.validateStopLocation,
              onChanged: (_) => _clearServerErrors(),
              textInputAction: TextInputAction.next,
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _orderController,
              enabled: !_isLoading,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: false,
              ),
              decoration: InputDecoration(
                labelText: 'Stop Order (Sequence)*',
                hintText: 'e.g. 1',
                prefixIcon: const Icon(Icons.format_list_numbered),
                border: const OutlineInputBorder(),
                errorText: _fieldErrors['stop_order'],
              ),
              validator: RouteValidators.validateStopOrder,
              onChanged: (_) => _clearServerErrors(),
              textInputAction: TextInputAction.done,
            ),

            const SizedBox(height: 16),

            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Pickup Point Available'),
                    subtitle: const Text(
                      'Allow employees to board at this stop',
                    ),
                    secondary: const Icon(Icons.person_pin_circle_outlined),
                    value: _pickupAvailable,
                    onChanged: _isLoading
                        ? null
                        : (value) {
                            setState(() {
                              _pickupAvailable = value;
                            });
                            _clearServerErrors();
                          },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Drop Point Available'),
                    subtitle: const Text(
                      'Allow employees to alight at this stop',
                    ),
                    secondary: const Icon(Icons.where_to_vote_outlined),
                    value: _dropAvailable,
                    onChanged: _isLoading
                        ? null
                        : (value) {
                            setState(() {
                              _dropAvailable = value;
                            });
                            _clearServerErrors();
                          },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _saveStop,
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: theme.colorScheme.primary.withValues(
                    alpha: 0.55,
                  ),
                  disabledForegroundColor: Colors.white,
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor: AlwaysStoppedAnimation(Colors.white),
                        ),
                      )
                    : const Text('Save Stop'),
              ),
            ),

            const SizedBox(height: 12),

            SizedBox(
              height: 50,
              child: OutlinedButton(
                onPressed: _isLoading ? null : _cancel,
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
