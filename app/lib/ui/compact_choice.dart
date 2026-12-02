import 'package:flutter/material.dart';

/// A small dropdown for a choice between more than two things (style guide
/// §7a.2). One shape everywhere, so a page of preferences does not have three
/// ways of offering a choice. Used by Settings and the backup rows.
///
/// [current] is shown even when it is not in [values] (a value saved by an
/// older or newer Openote), so the menu never claims something else is set.
Widget compactChoice<T>(BuildContext context, List<T> values, T current,
    void Function(T) set, String Function(T) label,
    {String? Function(T)? tip}) {
  final all = values.contains(current) ? values : [...values, current];
  return DropdownButtonHideUnderline(
    child: DropdownButton<T>(
      value: current,
      isDense: true,
      // From the theme's text, not a bare TextStyle: a dropdown's style
      // replaces its default outright, so a bare one loses the app's font.
      style: Theme.of(context).textTheme.bodyMedium!.copyWith(
          fontSize: 12, color: Theme.of(context).colorScheme.onSurface),
      items: [
        for (final v in all)
          DropdownMenuItem(
            value: v,
            child: switch (tip?.call(v)) {
              final t? => Tooltip(message: t, child: Text(label(v))),
              _ => Text(label(v)),
            },
          ),
      ],
      onChanged: (v) => v == null ? null : set(v),
    ),
  );
}
