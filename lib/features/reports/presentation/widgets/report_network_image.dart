import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../report_providers.dart';

/// Widget gambar laporan yang tangguh untuk Web & Mobile.
/// Mencoba URL publik terlebih dahulu; jika gagal (misal bucket masih private),
/// otomatis mencoba Signed URL Supabase Storage sebelum menampilkan fallback.
class ReportNetworkImage extends ConsumerStatefulWidget {
  final String? storagePath;
  final BoxFit fit;
  final Widget Function(BuildContext context)? fallbackBuilder;

  const ReportNetworkImage({
    super.key,
    required this.storagePath,
    this.fit = BoxFit.cover,
    this.fallbackBuilder,
  });

  @override
  ConsumerState<ReportNetworkImage> createState() => _ReportNetworkImageState();
}

class _ReportNetworkImageState extends ConsumerState<ReportNetworkImage> {
  String? _signedUrl;
  bool _triedSigned = false;
  bool _bothFailed = false;

  @override
  void didUpdateWidget(covariant ReportNetworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.storagePath != widget.storagePath) {
      _signedUrl = null;
      _triedSigned = false;
      _bothFailed = false;
    }
  }

  Future<void> _trySignedFallback() async {
    if (_triedSigned || widget.storagePath == null || widget.storagePath!.isEmpty) {
      if (mounted && !_bothFailed) {
        setState(() => _bothFailed = true);
      }
      return;
    }
    _triedSigned = true;
    final repo = ref.read(reportRepositoryProvider);
    final signed = await repo.createSignedImageUrl(widget.storagePath!);
    if (!mounted) return;
    if (signed != null && signed.isNotEmpty) {
      setState(() => _signedUrl = signed);
    } else {
      setState(() => _bothFailed = true);
    }
  }

  Widget _buildFallback(BuildContext context) {
    if (widget.fallbackBuilder != null) {
      return widget.fallbackBuilder!(context);
    }
    return const Center(
      child: Icon(Icons.broken_image_outlined, size: 32),
    );
  }

  @override
  Widget build(BuildContext context) {
    final path = widget.storagePath?.trim();
    if (path == null || path.isEmpty || _bothFailed) {
      return _buildFallback(context);
    }

    final repo = ref.watch(reportRepositoryProvider);
    final url = _signedUrl ?? repo.getPublicImageUrl(path);
    if (url.isEmpty) {
      return _buildFallback(context);
    }

    return Image.network(
      url,
      fit: widget.fit,
      loadingBuilder: (_, child, progress) {
        if (progress == null) return child;
        return const Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
      errorBuilder: (_, _, _) {
        if (!_triedSigned) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _trySignedFallback();
          });
          return const Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }
        return _buildFallback(context);
      },
    );
  }
}
