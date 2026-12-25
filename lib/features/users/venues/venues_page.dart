// lib/features/users/venues/venues_page.dart

import 'package:flutter/material.dart';
import 'package:interufmt/core/theme/app_colors.dart';
import 'package:interufmt/core/utils/error_messages.dart';
import 'package:interufmt/core/utils/safe_set_state.dart';
import 'package:interufmt/core/widgets/app_states.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/data/models/venues_model.dart';
import '../../../core/data/repositories/venues_repository.dart';

class VenuesPage extends StatefulWidget {
  const VenuesPage({super.key});

  @override
  VenuesPageState createState() => VenuesPageState();
}

class VenuesPageState extends State<VenuesPage> with SafeSetState {
  late VenuesRepository _repository;

  List<Venue> _venues = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _repository = VenuesRepository(Supabase.instance.client);
    _loadVenues();
  }

  Future<void> _loadVenues() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      final venues = await _repository.getAllVenues();

      setState(() {
        _venues = venues;
        _isLoading = false;
      });
    } catch (error) {
      setState(() {
        _isLoading = false;
        _errorMessage = friendlyErrorMessage(error, action: 'carregar locais');
      });
    }
  }

  Future<void> _openMap(Venue venue) async {
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': '${venue.lat},${venue.lng}',
    });

    // Não usa canLaunchUrl: no Android 11+ ele devolve false para links https
    // quando o manifesto não declara <queries>, e o mapa nunca abria.
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o mapa')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Locais')),
      body: _isLoading
          ? const AppListSkeleton()
          : _errorMessage != null
          ? AppErrorState(message: _errorMessage!, onRetry: _loadVenues)
          : _venues.isEmpty
          ? const AppEmptyState(
              icon: Icons.location_off_outlined,
              title: 'Nenhum local divulgado ainda',
              message: 'Os locais dos jogos aparecem aqui.',
            )
          : RefreshIndicator(
              onRefresh: _loadVenues,
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _venues.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, index) => _buildVenueCard(_venues[index]),
              ),
            ),
    );
  }

  Widget _buildVenueCard(Venue venue) {
    final hasCoordinates = venue.lat != null && venue.lng != null;
    final address = venue.address ?? '';

    return Card(
      margin: EdgeInsets.zero,
      color: AppColors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              venue.name,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryText,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              address.isEmpty ? 'Endereço a confirmar' : address,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.secondaryText,
              ),
            ),
            if (hasCoordinates) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _openMap(venue),
                icon: const Icon(Icons.map_outlined),
                label: const Text('Abrir no mapa'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
