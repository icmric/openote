import 'package:archive/archive.dart';

/// Whether what a zip says about its own entries is believable.
///
/// Every size in a zip's headers is the sender's claim. Inflating an entry
/// allocates what it claims, so a file of a few kilobytes can ask for
/// gigabytes. Deflate cannot expand by more than about 1032 times, so an
/// entry that claims more than its own bytes could ever produce is lying, and
/// the whole file is refused before any entry is read (cluster 3 of the
/// issue sweep).
///
/// [maxEntry] and [maxTotal] are limits of ours for formats with a known
/// scale. They are not the defence; the ratio is.
bool zipClaimsFit(Archive archive,
    {int maxEntry = 1 << 33, int maxTotal = 1 << 34}) {
  const slack = 1024;
  var total = 0;
  for (final f in archive.files) {
    if (!f.isFile) continue;
    final held = f.rawContent?.length;
    if (f.size < 0 || f.size > maxEntry) return false;
    if (held != null && f.size > held * 1032 + slack) return false;
    total += f.size;
    if (total > maxTotal) return false;
  }
  return true;
}
