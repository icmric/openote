/// What went wrong talking to Microsoft, as a kind rather than a sentence.
///
/// The OneNote code has no language to speak in, so it says *which* problem
/// it was and the screen says it in the reader's words (`graphProblemIn` in
/// `lib/l10n/labels.dart`). Every kind is one a person can act on, or at
/// least one that tells them their notes are safe.
library;

enum GraphProblem {
  /// The stored sign-in has run out; signing in again fixes it.
  signedOut,

  /// This build was made without a Microsoft app id.
  noSignInSetUp,

  /// The browser would not open for the sign-in.
  noBrowser,

  /// The sign-in was started and not finished.
  signInUnfinished,

  /// The browser came back with a sign-in Openote did not start.
  signInMismatch,

  /// Microsoft could not be reached, or stopped answering partway.
  unreachable,

  /// Microsoft answered with something that could not be read.
  unreadableReply,

  /// The person's organisation has not approved Openote.
  notApproved,

  /// Microsoft refused this copy of Openote: a fault on our side.
  appRefused,

  /// Openote was not given permission to read the notebooks.
  needsPermission,

  /// Microsoft would not complete the sign-in, for a reason it did not name.
  signInRefused,

  /// Microsoft is asking Openote to slow down, or is having trouble.
  busy,

  /// A page, or OneNote itself, could not be read just then.
  readFailed,

  /// Microsoft would not let Openote read that notebook.
  notebookRefused,

  /// The notebook is no longer in OneNote.
  notebookGone,

  /// The person pressed Stop.
  stopped,

  /// Microsoft's own words about a failed sign-in, carried in `details`.
  microsoftSaid,

  /// What was pasted is not a OneNote link Openote can use.
  linkNotUnderstood,

  /// Microsoft would not open the link: expired, removed, or no access.
  linkNotOpenable,

  /// The link belongs to the other kind of account than the one signed in.
  wrongAccountKind,

  /// A link to a personal notebook, which this version cannot bring in yet.
  linkPersonalSoon,

  /// The link asks for a sign-in, so it is not shared with anyone who has it.
  linkNotPublic,

  /// A step of the link import stopped getting anything for too long.
  linkStalled,

  /// This device has no browser part to open a link with.
  noBrowserComponent,

  /// Linux without the WebKitGTK package: the screen says what to install.
  noBrowserLinux,
}
