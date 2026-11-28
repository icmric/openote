/// Date helpers the planner's surfaces share. The words they say are in
/// `lib/l10n/planner_words.dart`, in the reader's language.
library;

/// Same calendar day? By fields rather than by subtracting instants, which is
/// off by one on the two days a year the clocks change.
bool daysEqual(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
