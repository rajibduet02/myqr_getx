import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../core/services/ad_service.dart';
import 'glass_container.dart';

export '../../core/services/ad_service.dart' show AdPlacement;

class AdBannerWidget extends StatefulWidget {
  const AdBannerWidget({super.key, required this.placement});

  final AdPlacement placement;

  @override
  State<AdBannerWidget> createState() => _AdBannerWidgetState();
}

class _AdBannerWidgetState extends State<AdBannerWidget> {
  AdService? _ads;
  AdBannerSlot? _slot;
  bool _syncScheduled = false;

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<AdService>()) {
      _ads = Get.find<AdService>();
      _ads!.addListener(_onAdsChanged);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scheduleSync();
  }

  @override
  void didUpdateWidget(AdBannerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.placement != widget.placement) {
      _slot = null;
      _scheduleSync();
    }
  }

  @override
  void dispose() {
    _ads?.removeListener(_onAdsChanged);
    final ads = _ads;
    final placement = widget.placement;
    if (ads != null) {
      ads.releasePlacement(placement);
    }
    super.dispose();
  }

  void _onAdsChanged() {
    final ads = _ads;
    if (ads == null || !ads.adsAllowed) {
      _slot = null;
    } else {
      _slot = ads.slotFor(widget.placement);
    }
    if (mounted) {
      setState(() {});
    }
    _scheduleSync();
  }

  void _scheduleSync() {
    if (_syncScheduled) {
      return;
    }
    _syncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncScheduled = false;
      _sync();
    });
  }

  bool _isVisible(BuildContext context) {
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) {
      return false;
    }
    return TickerMode.valuesOf(context).enabled;
  }

  Future<void> _sync() async {
    final ads = _ads;
    if (!mounted || ads == null) {
      return;
    }
    if (!_isVisible(context) || !ads.adsAllowed) {
      if (_slot != null) {
        setState(() => _slot = null);
      }
      ads.releasePlacement(widget.placement);
      return;
    }
    final slot = await ads.ensureVisibleSlot(widget.placement);
    if (!mounted || !ads.adsAllowed || !_isVisible(context)) {
      return;
    }
    setState(() => _slot = slot);
  }

  @override
  Widget build(BuildContext context) {
    final ads = _ads;
    final slot = _slot;
    if (ads == null ||
        !ads.adsAllowed ||
        slot == null ||
        slot.isReleased ||
        !_isVisible(context)) {
      return const SizedBox.shrink();
    }

    return ListenableBuilder(
      listenable: slot,
      builder: (context, _) {
        if (slot.isReleased) {
          return const SizedBox.shrink();
        }

        return Center(
          child: GlassContainer(
            padding: const EdgeInsets.all(4),
            borderRadius: 12,
            blur: 10,
            child: SizedBox(
              width: slot.banner.size.width.toDouble(),
              height: slot.banner.size.height.toDouble(),
              child: AdWidget(ad: slot.banner),
            ),
          ),
        );
      },
    );
  }
}
