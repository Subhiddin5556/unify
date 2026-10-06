/// Whether a lesson is a recitation, which students do not have to attend.
///
/// The university's published grid marks these with a separate tag, and the
/// importer carries it into the lesson's notes as "· Recitation" — so the notes
/// column is where this fact actually lives today. It is read in one place,
/// here, rather than in each widget that wants to show it.
///
/// If an admin ever needs to set this per lesson by hand it wants a column of
/// its own; until then, deriving it keeps one source of truth.
bool isRecitationNote(String? notes) {
  if (notes == null) {
    return false;
  }
  return notes.toLowerCase().contains('recitation');
}
