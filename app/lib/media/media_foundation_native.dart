/// Whether Windows' own media engine can be loaded (the native half).
library;

import 'dart:ffi';

/// Throws when `mfplat.dll` (Media Foundation) is not on this machine: an "N"
/// edition of Windows without the Media Feature Pack.
void loadMediaFoundation() {
  DynamicLibrary.open('mfplat.dll');
}
