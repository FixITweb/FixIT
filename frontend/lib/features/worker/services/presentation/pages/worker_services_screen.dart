import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/worker_services_bloc.dart';
import '../bloc/worker_services_event.dart';
import '../bloc/worker_services_state.dart';
import '../../../dashboard/presentation/widgets/worker_bottom_nav.dart';
import '../../../../../core/network/api_client.dart';
import '../../../../services/data/datasources/services_api.dart';
import '../../../../services/data/repositories/services_repository.dart';
import '../../../../services/data/models/service_model.dart';
import '../../../../../core/utils/location_helper.dart';
import '../../../../../shared/widgets/service_location_selector.dart';
import 'package:latlong2/latlong.dart';
import '../../../../../shared/widgets/fixit_ui.dart';

class WorkerServicesScreen extends StatelessWidget {
  const WorkerServicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => WorkerServicesBloc(
        ServiceRepository(ServiceApi(ApiClient())),
      )..add(LoadWorkerServices()),
      child: const WorkerServicesView(),
    );
  }
}

class WorkerServicesView extends StatelessWidget {
  const WorkerServicesView({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text("My Services"),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => context.read<WorkerServicesBloc>().add(LoadWorkerServices()),
          ),
        ],
      ),
      body: BlocConsumer<WorkerServicesBloc, WorkerServicesState>(
        listener: (context, state) {
          String? msg;
          var error = false;
          if (state is WorkerServiceAdded) msg = state.message;
          if (state is WorkerServiceUpdated) msg = state.message;
          if (state is WorkerServiceDeleted) msg = state.message;
          if (state is WorkerServiceActionFailed) {
            msg = state.message;
            error = true;
          }
          if (msg == null) return;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(msg), backgroundColor: error ? scheme.error : null));
        },
        // Keep the list on screen while saving; only the first load shows a spinner.
        buildWhen: (prev, next) =>
            next is WorkerServicesLoaded ||
            next is WorkerServicesError ||
            (next is WorkerServicesLoading && prev is! WorkerServicesLoaded),
        builder: (context, state) {
          if (state is WorkerServicesError) {
            return EmptyView(
              icon: Icons.wifi_off_rounded,
              title: "Couldn't load your services",
              body: state.message,
              action: FilledButton(
                onPressed: () => context.read<WorkerServicesBloc>().add(LoadWorkerServices()),
                child: const Text('Try again'),
              ),
            );
          }
          if (state is! WorkerServicesLoaded) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.services.isEmpty) {
            return EmptyView(
              icon: Icons.handyman_rounded,
              title: 'No Services Yet',
              body: 'Add your first service so nearby customers can find and book you.',
              action: FilledButton.icon(
                onPressed: () => showServiceEditor(context),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add Service'),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => context.read<WorkerServicesBloc>().add(LoadWorkerServices()),
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
              itemCount: state.services.length,
              itemBuilder: (context, index) {
                final service = state.services[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: FadeSlideIn(
                    index: index,
                    child: _ServiceCard(
                      service: service,
                      onEdit: () => showServiceEditor(context, service: service),
                      onDelete: () => _confirmDelete(context, service),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showServiceEditor(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Service'),
      ),
      bottomNavigationBar: const WorkerBottomNav(currentIndex: 1),
    );
  }

  void _confirmDelete(BuildContext context, ServiceModel service) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Delete service?'),
        content: Text('"${service.title}" will disappear from search. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogCtx).colorScheme.error,
              foregroundColor: Theme.of(dialogCtx).colorScheme.onError,
            ),
            onPressed: () {
              context.read<WorkerServicesBloc>().add(DeleteWorkerService(service.id));
              Navigator.pop(dialogCtx);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

/// Opens the add/edit form as a bottom sheet.
void showServiceEditor(BuildContext context, {ServiceModel? service}) {
  final bloc = context.read<WorkerServicesBloc>();
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => BlocProvider.value(value: bloc, child: _ServiceEditor(service: service)),
  );
}

class _ServiceEditor extends StatefulWidget {
  final ServiceModel? service;
  const _ServiceEditor({this.service});

  @override
  State<_ServiceEditor> createState() => _ServiceEditorState();
}

class _ServiceEditorState extends State<_ServiceEditor> {
  static const _defaultCategories = [
    'Plumbing', 'Electrical', 'Appliances', 'Phone Repair', 'Carpentry', 'Painting', 'Cleaning',
  ];

  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.service?.title ?? '');
  late final _category = TextEditingController(text: widget.service?.category ?? '');
  late final _price = TextEditingController(
      text: widget.service == null ? '' : widget.service!.price.toStringAsFixed(widget.service!.price % 1 == 0 ? 0 : 2));
  late final _desc = TextEditingController(text: widget.service?.description ?? '');
  LatLng? _location;
  bool _locationMissing = false;
  List<String> _categories = _defaultCategories;

  bool get _isEdit => widget.service != null;

  @override
  void initState() {
    super.initState();
    final s = widget.service;
    if (s != null && LocationHelper.isValidCoordinates(s.latitude, s.longitude)) {
      _location = LatLng(s.latitude, s.longitude);
    }
    // Suggest the categories already in use, so customers' filters match.
    context.read<WorkerServicesBloc>().serviceRepository.getCategories().then((live) {
      if (!mounted) return;
      setState(() => _categories = {...live, ..._defaultCategories}.toList());
    }).catchError((_) {});
  }

  @override
  void dispose() {
    for (final c in [_title, _category, _price, _desc]) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    final valid = _form.currentState!.validate();
    setState(() => _locationMissing = _location == null);
    if (!valid || _location == null) return;
    final price = double.parse(_price.text.trim());
    final bloc = context.read<WorkerServicesBloc>();
    if (_isEdit) {
      bloc.add(UpdateWorkerService(
        id: widget.service!.id,
        title: _title.text.trim(),
        category: _category.text.trim(),
        price: price,
        description: _desc.text.trim(),
        latitude: _location!.latitude,
        longitude: _location!.longitude,
      ));
    } else {
      bloc.add(AddWorkerService(
        title: _title.text.trim(),
        category: _category.text.trim(),
        price: price,
        description: _desc.text.trim(),
        latitude: _location!.latitude,
        longitude: _location!.longitude,
      ));
    }
    Navigator.pop(context);
  }

  String? _required(String? v, String what) => (v ?? '').trim().isEmpty ? 'Enter $what' : null;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.9,
        maxChildSize: 0.95,
        builder: (context, scroll) => Form(
          key: _form,
          child: ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            children: [
              Text(_isEdit ? 'Edit service' : 'Add a service', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text('Customers see this when they search near you.', style: TextStyle(color: scheme.onSurfaceVariant)),
              const SizedBox(height: 18),
              TextFormField(
                controller: _title,
                maxLength: 120,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Title', hintText: 'e.g. Kitchen sink & pipe repair'),
                validator: (v) => _required(v, 'a title'),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _category,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Category'),
                validator: (v) => _required(v, 'a category'),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in _categories)
                    ChoiceChip(
                      label: Text(c),
                      selected: _category.text.trim().toLowerCase() == c.toLowerCase(),
                      onSelected: (_) => setState(() => _category.text = c),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Starting price', prefixText: '\$ '),
                validator: (v) {
                  final n = double.tryParse((v ?? '').trim());
                  if (n == null) return 'Enter a price, e.g. 25';
                  if (n < 0) return "Price can't be negative";
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _desc,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'What you do, what tools you bring, how fast you can come…',
                  alignLabelWithHint: true,
                ),
                validator: (v) => _required(v, 'a short description'),
              ),
              const SizedBox(height: 16),
              ServiceLocationSelector(
                location: _location,
                onChanged: (loc) => setState(() {
                  _location = loc;
                  _locationMissing = false;
                }),
              ),
              if (_locationMissing)
                Padding(
                  padding: const EdgeInsets.only(top: 8, left: 4),
                  child: Text('Choose where you work from', style: TextStyle(color: scheme.error, fontSize: 12.5)),
                ),
              const SizedBox(height: 22),
              FilledButton(onPressed: _submit, child: Text(_isEdit ? 'Save changes' : 'Publish service')),
            ],
          ),
        ),
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  final ServiceModel service;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ServiceCard({required this.service, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SectionCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 70,
            decoration: BoxDecoration(
              gradient: categoryGradient(service.category),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(service.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ),
                const Spacer(),
                RatingPill(rating: service.rating),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(service.title,
                          maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Text(formatMoney(service.price),
                          style: const TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 19, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(service.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13.5, height: 1.35)),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit'),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(foregroundColor: scheme.error),
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Delete'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
