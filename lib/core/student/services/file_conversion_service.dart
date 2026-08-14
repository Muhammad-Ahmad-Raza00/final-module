/// Converts a learning resource's file to PDF before the student downloads
/// it, so Learning Resources always hand the student a PDF regardless of
/// what format the teacher originally uploaded (pdf/ppt/docx/notes).
///
/// Real PPT/DOCX -> PDF conversion has to happen server-side (e.g. a cloud
/// function running LibreOffice headless, or a conversion API) — a Flutter
/// client can't do this offline. This interface exists so the Student UI
/// can be wired up now and a real backend call swapped in later without
/// touching any screen code.
abstract class FileConversionService {
  /// Returns a URL to a PDF version of [fileUrl]. If [sourceType] is
  /// already 'pdf', implementations may return [fileUrl] unchanged.
  Future<String> convertToPdf({required String fileUrl, required String sourceType});
}

/// Fake implementation — no real conversion happens. It simulates the
/// round-trip delay a real conversion service would have, and returns a
/// `.pdf`-suffixed stand-in URL so the download flow is fully exercised
/// end-to-end. Swap for a real implementation (calling your conversion
/// backend) later; nothing else needs to change.
class FakeFileConversionService implements FileConversionService {
  @override
  Future<String> convertToPdf({required String fileUrl, required String sourceType}) async {
    if (sourceType == 'pdf') return fileUrl;

    // Simulated conversion latency.
    await Future.delayed(const Duration(milliseconds: 700));

    final withoutExtension = fileUrl.contains('.')
        ? fileUrl.substring(0, fileUrl.lastIndexOf('.'))
        : fileUrl;
    return '$withoutExtension.pdf';
  }
}
