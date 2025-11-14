import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

class StableNetworkImage extends StatefulWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit? fit;
  final int? cacheWidth;
  final Widget Function(BuildContext, Object, StackTrace?)? errorBuilder;
  final Widget Function(BuildContext, Widget, ImageChunkEvent?)? loadingBuilder;

  const StableNetworkImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit,
    this.cacheWidth,
    this.errorBuilder,
    this.loadingBuilder,
  });

  @override
  State<StableNetworkImage> createState() => _StableNetworkImageState();
}

class _StableNetworkImageState extends State<StableNetworkImage> {
  late List<String> _candidates;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _buildCandidates();
  }

  @override
  void didUpdateWidget(covariant StableNetworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) {
      _buildCandidates();
    }
  }

  void _buildCandidates() {
    _index = 0;
    final url = widget.imageUrl;
    final list = <String>{};
    list.add(url);
    // Try lowercase extension variant (e.g., .JPG -> .jpg)
    final dot = url.lastIndexOf('.');
    if (dot > 0 && dot < url.length - 1) {
      final lower = url.substring(0, dot) + url.substring(dot).toLowerCase();
      list.add(lower);
    }
    // Try replacing /storage/ with /public/storage/
    if (url.contains('/storage/') && !url.contains('/public/storage/')) {
      list.add(url.replaceFirst('/storage/', '/public/storage/'));
    }
    // Try mapping Laravel storage to public images paths commonly used by the app
    if (url.contains('/storage/avatars/')) {
      list.add(url.replaceFirst('/storage/avatars/', '/images/avatars/'));
    }
    if (url.contains('/storage/') && !url.contains('/storage/avatars/')) {
      list.add(url.replaceFirst('/storage/', '/images/'));
    }
    // If using /avatars/ path with timestamped filenames like avatar_<id>_<ts>.ext,
    // also try without the timestamp: avatar_<id>.ext
    if (url.contains('/avatars/')) {
      final lastSlash = url.lastIndexOf('/');
      if (lastSlash >= 0 && lastSlash < url.length - 1) {
        final fname = url.substring(lastSlash + 1);
        final dot2 = fname.lastIndexOf('.');
        String nameNoExt = fname;
        String ext = '';
        if (dot2 > 0) {
          nameNoExt = fname.substring(0, dot2);
          ext = fname.substring(dot2); // includes dot
        }
        // Remove trailing timestamp if pattern avatar_<id>_<ts>
        final parts = nameNoExt.split('_');
        String? idPart;
        if (parts.length >= 3) {
          final maybeTs = parts.last;
          if (int.tryParse(maybeTs) != null) {
            idPart = parts[1];
            final withoutTs = parts.sublist(0, parts.length - 1).join('_') + ext;
            final rebuilt = '${url.substring(0, lastSlash + 1)}$withoutTs';
            list.add(rebuilt);
          }
        }
        // Try id-only filenames
        if (idPart != null) {
          list.add('${url.substring(0, lastSlash + 1)}$idPart$ext');
          list.add('${url.substring(0, lastSlash + 1)}user_$idPart$ext');
          list.add('${url.substring(0, lastSlash + 1)}profile_$idPart$ext');
          list.add('${url.substring(0, lastSlash + 1)}avatar_$idPart$ext');
        }
        // Try alternative extensions
        final altExts = <String>{'.png', '.jpg', '.jpeg', '.webp'};
        if (ext.isNotEmpty) altExts.remove(ext.toLowerCase());
        for (final ae in altExts) {
          list.add('${url.substring(0, lastSlash + 1)}$nameNoExt$ae');
          if (idPart != null) {
            list.add('${url.substring(0, lastSlash + 1)}$idPart$ae');
            list.add('${url.substring(0, lastSlash + 1)}avatar_$idPart$ae');
            list.add('${url.substring(0, lastSlash + 1)}user_$idPart$ae');
            list.add('${url.substring(0, lastSlash + 1)}profile_$idPart$ae');
          }
        }
      }
      // Try directory variants for the same filename
      const dirs = ['/images/avatars/', '/storage/avatars/', '/public/avatars/', '/uploads/avatars/', '/avatars/'];
      for (final d in dirs) {
        if (!url.contains(d)) {
          list.add(url.replaceFirst(RegExp('/(images/avatars|storage/avatars|public/avatars|uploads/avatars|avatars)/'), d));
        }
      }
    }
    _candidates = list.toList();
  }

  void _tryNext() {
    if (!mounted) return;
    if (_index + 1 < _candidates.length) {
      setState(() => _index++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUrl = _candidates[_index];
    return CachedNetworkImage(
      key: ValueKey(currentUrl),
      imageUrl: currentUrl,
      width: widget.width,
      height: widget.height,
      fit: widget.fit ?? BoxFit.cover,
      memCacheWidth: widget.cacheWidth,
      placeholder: (context, url) => Container(
        width: widget.width,
        height: widget.height,
        color: const Color(0xFFE5ECF6),
        child: const Center(
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
      errorWidget: (context, url, error) {
        debugPrint('IMG ERROR for $url => $error');
        // Try next candidate once
        WidgetsBinding.instance.addPostFrameCallback((_) => _tryNext());
        // Show placeholder while retrying
        return Container(
          width: widget.width,
          height: widget.height,
          color: const Color(0xFFE5ECF6),
          child: Center(
            child: Icon(
              Icons.broken_image,
              color: Colors.grey[400],
              size: widget.height != null && widget.height! < 50 ? 16 : 24,
            ),
          ),
        );
      },
      httpHeaders: const {
        'User-Agent': 'Flutter App',
        'Accept': 'image/*',
      },
      fadeInDuration: const Duration(milliseconds: 200),
      fadeOutDuration: const Duration(milliseconds: 200),
    );
  }
}
