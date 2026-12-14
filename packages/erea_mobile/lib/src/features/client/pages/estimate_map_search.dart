part of 'estimate_map_page.dart';

class _CenterPin extends StatelessWidget {
  /// Le client fait glisser la carte : l'épingle se soulève, son ombre reste
  /// au sol (même geste que les apps de VTC).
  final bool lifted;

  const _CenterPin({this.lifted = false});

  @override
  Widget build(BuildContext context) {
    const duration = Duration(milliseconds: 180);
    return SizedBox(
      width: 60,
      height: 90,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Ombre au sol, exactement sur le lieu choisi.
          AnimatedContainer(
            duration: duration,
            width: lifted ? 14 : 8,
            height: lifted ? 5 : 4,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: lifted ? 0.18 : 0.3),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          AnimatedSlide(
            duration: duration,
            curve: Curves.easeOut,
            offset: Offset(0, lifted ? -0.42 : -0.26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: ReaColors.black,
                    shape: BoxShape.circle,
                    border: Border.all(color: ReaColors.white, width: 2.5),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: CircleAvatar(
                      radius: 5.5,
                      backgroundColor: ReaColors.yellow,
                    ),
                  ),
                ),
                Container(width: 3, height: 13, color: ReaColors.black),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _BottomSheet — panneau inférieur compact (hauteur = contenu)
// ─────────────────────────────────────────────────────────────────────────────

class _BottomSheet extends StatelessWidget {
  final Widget child;

  const _BottomSheet({required this.child});

  @override
  Widget build(BuildContext context) {
    // Plafond : le panneau ne doit jamais couvrir plus de 62 % de l'écran.
    final maxHeight = MediaQuery.sizeOf(context).height * 0.62;

    return Container(
      width: double.infinity,
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        boxShadow: [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 20,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          // Filet de sécurité pour très petits écrans : le contenu est compact,
          // il n'y a normalement aucun défilement.
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: ReaColors.greyBorder,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              // Les changements de contenu font glisser le panneau en
              // douceur au lieu de le faire sauter.
              AnimatedSize(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: child,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _SearchView — phase recherche + résultats + confirmation
// ─────────────────────────────────────────────────────────────────────────────

class _SearchView extends StatelessWidget {
  final bool home;
  final String currency;
  final bool locating;
  final bool searching;
  final bool refreshing;
  final bool quoteLoading;
  final String address;
  final bool adjustable;
  final String? locationError;
  final String? searchError;
  final String? quoteError;
  final String? confirmError;
  final int providerCount;
  final double minPrice;
  final double maxPrice;
  final List<Json> salons;
  final Json? selectedSalon;
  final Json? quote;
  final _Phase phase;
  final VoidCallback? onLocate;
  final Future<void> Function() onSearch;
  final void Function(Json) onSelectSalon;
  final VoidCallback? onConfirm;

  const _SearchView({
    required this.home,
    required this.currency,
    required this.locating,
    required this.searching,
    required this.refreshing,
    required this.quoteLoading,
    required this.address,
    required this.adjustable,
    required this.locationError,
    required this.searchError,
    required this.quoteError,
    required this.confirmError,
    required this.providerCount,
    required this.minPrice,
    required this.maxPrice,
    required this.salons,
    required this.selectedSalon,
    required this.quote,
    required this.phase,
    required this.onLocate,
    required this.onSearch,
    required this.onSelectSalon,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // En-tête compact : devise + titre
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: ReaColors.warmSurface,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                currency,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                home
                    ? 'Professionnels autour de vous'
                    : 'Salons autour de vous',
                style: const TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (locating || searching || refreshing || quoteLoading)
              const ReaSkeleton(width: 14, height: 14, circle: true),
          ],
        ),
        const SizedBox(height: 4),
        // Adresse
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.my_location, size: 13, color: ReaColors.accentInk),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                address,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  height: 1.3,
                  color: ReaColors.textMuted,
                ),
              ),
            ),
          ],
        ),
        if (adjustable && locationError == null) ...[
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.only(left: 18),
            child: Text(
              tr('Déplacez la carte pour ajuster le lieu.'),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                color: ReaColors.textSubtle,
              ),
            ),
          ),
        ],
        // Erreur GPS
        if (locationError != null) ...[
          const SizedBox(height: 8),
          _Notice(
            icon: Icons.location_off_outlined,
            color: ReaColors.warning,
            text: locationError!,
            action: 'Réessayer',
            onAction: onLocate,
          ),
        ],
        const SizedBox(height: 12),
        // Contenu principal
        if (searchError != null)
          _EmptyResult(message: searchError!, onRetry: onSearch)
        else if (locationError != null && phase != _Phase.results)
          _EmptyResult(
            message: 'Activez la localisation GPS puis réessayez.',
            onRetry: onLocate,
          )
        else if (searching)
          const _Searching()
        else if (home)
          _HomeResults(
            providerCount: providerCount,
            minPrice: minPrice,
            maxPrice: maxPrice,
            currency: currency,
            quote: quote,
            quoteLoading: quoteLoading,
            quoteError: quoteError,
            confirmError: confirmError,
            onConfirm: onConfirm,
            onRetry: onSearch,
            phase: phase,
          )
        else ...[
          // Liste bornée : les salons défilent à l'intérieur, la page reste
          // sur un seul écran.
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 208),
            child: SingleChildScrollView(
              child: _SalonResults(
                salons: salons,
                currency: currency,
                selectedSalon: selectedSalon,
                onSelectSalon: onSelectSalon,
                onRetry: onSearch,
              ),
            ),
          ),
          if (salons.isNotEmpty) ...[
            const SizedBox(height: 12),
            _SalonEstimateSection(
              quote: quote,
              quoteLoading: quoteLoading,
              quoteError: quoteError,
              confirmError: confirmError,
              currency: currency,
              onConfirm: onConfirm,
              onRetry: onSearch,
              phase: phase,
            ),
          ],
        ],
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _HomeResults — résultats mode domicile avec fourchette + cartes pros
// ─────────────────────────────────────────────────────────────────────────────

class _HomeResults extends StatelessWidget {
  final int providerCount;
  final double minPrice;
  final double maxPrice;
  final String currency;
  final Json? quote;
  final bool quoteLoading;
  final String? quoteError;
  final String? confirmError;
  final VoidCallback? onConfirm;
  final Future<void> Function() onRetry;
  final _Phase phase;

  const _HomeResults({
    required this.providerCount,
    required this.minPrice,
    required this.maxPrice,
    required this.currency,
    required this.quote,
    required this.quoteLoading,
    required this.quoteError,
    required this.confirmError,
    required this.onConfirm,
    required this.onRetry,
    required this.phase,
  });

  @override
  Widget build(BuildContext context) {
    if (providerCount == 0) {
      return _EmptyResult(
        message: 'Aucun professionnel n’est disponible à proximité pour cette prestation. Réessayez ou choisissez un autre service.',
        onRetry: onRetry,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '$providerCount professionnel${providerCount > 1 ? 's' : ''} '
          'disponible${providerCount > 1 ? 's' : ''}',
          style: const TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: ReaColors.black,
          ),
        ),
        const SizedBox(height: 8),
        // Fourchette de prix ou devis + bouton de confirmation
        _PriceRangeSection(
          minPrice: minPrice,
          maxPrice: maxPrice,
          quote: quote,
          quoteLoading: quoteLoading,
          quoteError: quoteError,
          confirmError: confirmError,
          currency: currency,
          onConfirm: onConfirm,
          onRetry: onRetry,
          phase: phase,
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _PriceRangeSection — fourchette de prix + bouton Confirmer
// ─────────────────────────────────────────────────────────────────────────────

class _PriceRangeSection extends StatelessWidget {
  final double minPrice;
  final double maxPrice;
  final Json? quote;
  final bool quoteLoading;
  final String? quoteError;
  final String? confirmError;
  final String currency;
  final VoidCallback? onConfirm;
  final Future<void> Function() onRetry;
  final _Phase phase;

  const _PriceRangeSection({
    required this.minPrice,
    required this.maxPrice,
    required this.quote,
    required this.quoteLoading,
    required this.quoteError,
    required this.confirmError,
    required this.currency,
    required this.onConfirm,
    required this.onRetry,
    required this.phase,
  });

  @override
  Widget build(BuildContext context) {
    if (quoteLoading) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: ReaColors.warmSurface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ReaSkeleton(width: 84, height: 9),
                Spacer(),
                ReaSkeleton(width: 28, height: 9),
              ],
            ),
            SizedBox(height: 12),
            ReaSkeleton(height: 20),
            SizedBox(height: 10),
            ReaSkeleton(width: 190, height: 9),
          ],
        ),
      );
    }
    if (quoteError != null) {
      return _EmptyResult(message: quoteError!, onRetry: onRetry);
    }
    if (quote == null) return const SizedBox.shrink();

    // Fourchette : si minPrice == maxPrice, montrer prix fixe ; sinon fourchette
    final showRange = maxPrice > 0 && maxPrice != minPrice;
    final rangeText = showRange
        ? 'Entre ${money(minPrice, currency)} et ${money(maxPrice, currency)}'
        : quote != null
        ? money(quote!['total'], currency)
        : '—';

    final isConfirming = phase == _Phase.confirming;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ReaColors.warmSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'ESTIMATION',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                    color: ReaColors.accentInk,
                  ),
                ),
              ),
              if (showRange)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: ReaColors.yellow.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${(quote!['distance_km'] as num?)?.toStringAsFixed(1) ?? '0'} km',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: ReaColors.accentInk,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            rangeText,
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: showRange ? 17.0 : 24.0,
              fontWeight: FontWeight.w800,
              color: ReaColors.black,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            showRange
                ? 'Prix selon le professionnel sélectionné + déplacement'
                : 'Déplacement inclus · prestataire le plus proche',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: ReaColors.textMuted,
            ),
          ),
          if (confirmError != null) ...[
            const SizedBox(height: 8),
            Text(
              confirmError!,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: ReaColors.error,
              ),
            ),
          ],
          const SizedBox(height: 12),
          ReaButton(
            label: isConfirming
                ? tr('Confirmation en cours…')
                : tr('Confirmer la commande'),
            icon: isConfirming ? null : Icons.check_circle_outline,
            isLoading: isConfirming,
            onPressed: isConfirming ? null : onConfirm,
            height: 50,
          ),
          const SizedBox(height: 6),
          const Text(
            'Annulation gratuite · Paiement en espèces à la fin',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: ReaColors.textSubtle,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _SalonResults — liste des salons
// ─────────────────────────────────────────────────────────────────────────────

class _SalonResults extends StatelessWidget {
  final List<Json> salons;
  final String currency;
  final Json? selectedSalon;
  final void Function(Json) onSelectSalon;
  final Future<void> Function() onRetry;

  const _SalonResults({
    required this.salons,
    required this.currency,
    required this.selectedSalon,
    required this.onSelectSalon,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    if (salons.isEmpty) {
      return _EmptyResult(
        message:
            'Aucun salon disponible pour cette prestation dans cette devise.',
        onRetry: onRetry,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!salons.any(
          (s) => s['available'] == true && s['_open_now'] != false,
        )) ...[
          const _Notice(
            icon: Icons.schedule_outlined,
            color: ReaColors.warning,
            text: 'Aucun salon ouvert et disponible à cette heure. Les salons proches restent visibles ci-dessous.',
          ),
          const SizedBox(height: 10),
        ],
        for (var i = 0; i < salons.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _SalonTile(
            salon: salons[i],
            currency: currency,
            selected: selectedSalon?['id'] == salons[i]['id'],
            onTap: () => onSelectSalon(salons[i]),
          ),
        ],
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _SalonEstimateSection — devis salon + confirmation
// ─────────────────────────────────────────────────────────────────────────────

class _SalonEstimateSection extends StatelessWidget {
  final Json? quote;
  final bool quoteLoading;
  final String? quoteError;
  final String? confirmError;
  final String currency;
  final VoidCallback? onConfirm;
  final Future<void> Function() onRetry;
  final _Phase phase;

  const _SalonEstimateSection({
    required this.quote,
    required this.quoteLoading,
    required this.quoteError,
    required this.confirmError,
    required this.currency,
    required this.onConfirm,
    required this.onRetry,
    required this.phase,
  });

  @override
  Widget build(BuildContext context) {
    if (quoteLoading) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: ReaColors.warmSurface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ReaSkeleton(width: 84, height: 9),
            SizedBox(height: 12),
            ReaSkeleton(height: 20),
            SizedBox(height: 10),
            ReaSkeleton(width: 190, height: 9),
          ],
        ),
      );
    }
    if (quoteError != null) {
      return _EmptyResult(message: quoteError!, onRetry: onRetry);
    }
    if (quote == null) return const SizedBox.shrink();

    final isConfirming = phase == _Phase.confirming;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ReaColors.warmSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'ESTIMATION',
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
              color: ReaColors.accentInk,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            money(quote!['total'], currency),
            style: const TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: ReaColors.black,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Prix de la prestation au salon',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: ReaColors.textMuted,
            ),
          ),
          if (confirmError != null) ...[
            const SizedBox(height: 8),
            Text(
              confirmError!,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: ReaColors.error,
              ),
            ),
          ],
          const SizedBox(height: 12),
          ReaButton(
            label: isConfirming
                ? tr('Confirmation en cours…')
                : tr('Confirmer la commande'),
            icon: isConfirming ? null : Icons.check_circle_outline,
            isLoading: isConfirming,
            onPressed: isConfirming ? null : onConfirm,
            height: 50,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _DispatchView — compte à rebours actif après confirmation
// ─────────────────────────────────────────────────────────────────────────────
