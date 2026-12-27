/// The one way to show a notice at the foot of the window.
///
/// Every notice goes away by itself within [kToastMax]. Flutter keeps a
/// snackbar that carries an action (our **Undo**) on screen until it is swiped
/// away, and keeps none at all while the platform reports accessible
/// navigation, which a pen or touch laptop can. Neither is wanted here, so the
/// notice is told not to persist and, where the framework would not time it
/// out, a timer of ours closes it.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import '../theme/tokens.dart';

/// The longest any notice stays up.
const Duration kToastMax = Duration(seconds: 5);

/// Counts the menus and dialogs open on the app's navigator. A snackbar lives in
/// the page's scaffold, which a menu's or dialog's dark scrim covers, so while
/// any is open a notice is drawn in the navigator's own overlay instead, above
/// the scrim, where it can be read.
class ToastRoutes extends NavigatorObserver {
  int _popups = 0;
  bool get popupOpen => _popups > 0;

  void _add(Route<dynamic> r) {
    if (r is PopupRoute) _popups++;
  }

  void _drop(Route<dynamic> r) {
    if (r is PopupRoute && _popups > 0) _popups--;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _add(route);
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _drop(route);
  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _drop(route);
  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute != null) _drop(oldRoute);
    if (newRoute != null) _add(newRoute);
  }
}

/// The one observer; the app's navigator is given it (main.dart).
final ToastRoutes toastRoutes = ToastRoutes();

extension OnoteToast on ScaffoldMessengerState {
  /// [showSnackBar] with a ceiling on how long it stays.
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showToast(
      SnackBar bar) {
    final duration = bar.duration > kToastMax ? kToastMax : bar.duration;
    final controller = showSnackBar(SnackBar(
      key: bar.key,
      content: bar.content,
      backgroundColor: bar.backgroundColor,
      elevation: bar.elevation,
      margin: bar.margin,
      padding: bar.padding,
      width: bar.width,
      shape: bar.shape,
      hitTestBehavior: bar.hitTestBehavior,
      behavior: bar.behavior,
      action: bar.action,
      showCloseIcon: bar.showCloseIcon,
      closeIconColor: bar.closeIconColor,
      duration: duration,
      persist: false,
      animation: bar.animation,
      onVisible: bar.onVisible,
      dismissDirection: bar.dismissDirection,
      clipBehavior: bar.clipBehavior,
    ));
    // The framework starts no timer while accessible navigation is on.
    if (MediaQuery.maybeAccessibleNavigationOf(context) ?? false) {
      var closed = false;
      final timer = Timer(duration, () {
        if (!closed) controller.close();
      });
      controller.closed.whenComplete(() {
        closed = true;
        timer.cancel();
      });
    }
    // While a menu or dialog is open its scrim darkens the snackbar under it,
    // so the same notice is also drawn above the scrim, and goes with it.
    final overlay = toastRoutes.popupOpen ? toastRoutes.navigator?.overlay : null;
    if (overlay != null) {
      final close = _toastOnTop(overlay, bar, duration);
      controller.closed.whenComplete(close);
    }
    return controller;
  }
}

VoidCallback _toastOnTop(
    OverlayState overlay, SnackBar bar, Duration duration) {
  late final OverlayEntry entry;
  var gone = false;
  void close() {
    if (gone) return;
    gone = true;
    entry.remove();
  }

  entry = OverlayEntry(
    builder: (context) {
      final theme = Theme.of(context);
      final fg = theme.colorScheme.onInverseSurface;
      return Positioned(
        left: 0,
        right: 0,
        bottom: 24,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Material(
              key: const ValueKey('toast-on-top'),
              elevation: 8,
              color: bar.backgroundColor ?? theme.colorScheme.inverseSurface,
              borderRadius: OnoteRadius.lgAll,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Flexible(
                    child: DefaultTextStyle(
                      style: OnoteType.ui.copyWith(color: fg),
                      child: bar.content,
                    ),
                  ),
                  if (bar.action != null)
                    TextButton(
                      onPressed: () {
                        bar.action!.onPressed();
                        close();
                      },
                      child: Text(bar.action!.label,
                          style: TextStyle(color: theme.colorScheme.inversePrimary)),
                    ),
                ]),
              ),
            ),
          ),
        ),
      );
    },
  );
  overlay.insert(entry);
  Timer(duration, close);
  return close;
}
