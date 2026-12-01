import 'package:flutter/widgets.dart';

import 'tts_service.dart';

/// Phase 19 (CEO voice-interrupt rule): a voice started on one screen
/// or by one button must stop the moment the user leaves that screen,
/// without finishing its sentence. An autoplay voice on the new
/// screen then takes over; if the new screen has no voice, it stays
/// silent.
///
/// This observer is installed on the app's MaterialApp
/// (navigatorObservers in main.dart) and calls TtsService.stop() on
/// every route transition: push, pop, replace and remove. Because it
/// sits on the root navigator, it also covers modal bottom sheets and
/// dialogs, which are routes too.
///
/// Ordering with autoplay: the observer fires synchronously during
/// the route transition, while a new screen's autoplay speaks later
/// (initState plus a delay, e.g. the education screen's guarded
/// autoplay), so the stop always lands first and never kills the new
/// screen's own voice. A speak() issued by the tap that caused the
/// navigation also survives: it runs its own opening stop() after the
/// transition, superseding whatever played before.
///
/// The stop action is injectable so tests can record calls without
/// touching the real audio player.
class VoiceRouteObserver extends NavigatorObserver {
  final void Function() _onRouteChange;

  VoiceRouteObserver([void Function()? onRouteChange])
      : _onRouteChange = onRouteChange ?? (() => TtsService().stop());

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _onRouteChange();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _onRouteChange();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    _onRouteChange();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didRemove(route, previousRoute);
    _onRouteChange();
  }
}
