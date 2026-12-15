import 'dart:io';
import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../constants.dart';
import 'skleton/skelton.dart';

class NetworkImageWithLoader extends StatelessWidget {
  final BoxFit fit;

  const NetworkImageWithLoader(
    this.src, {
    super.key,
    this.fit = BoxFit.cover,
    this.radius = defaultPadding,
    this.width,
    this.height,
  });

  final String src;
  final double radius;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    if (src.trim().isEmpty) {
      return _ImageFallback(width: width, height: height, radius: radius);
    }
    if (src.startsWith('data:image/')) {
      try {
        final bytes = base64Decode(src.substring(src.indexOf(',') + 1));
        return ClipRRect(
          borderRadius: BorderRadius.all(Radius.circular(radius)),
          child: Image.memory(
            bytes,
            fit: fit,
            width: width,
            height: height,
            errorBuilder: (_, __, ___) =>
                _ImageFallback(width: width, height: height, radius: radius),
          ),
        );
      } catch (_) {
        return _ImageFallback(width: width, height: height, radius: radius);
      }
    }
    return ClipRRect(
      borderRadius: BorderRadius.all(Radius.circular(radius)),
      child: src.startsWith('assets/')
          ? Image.asset(
              src,
              fit: fit,
              width: width,
              height: height,
              errorBuilder: (_, __, ___) =>
                  _ImageFallback(width: width, height: height, radius: radius),
            )
          : src.startsWith('/')
              ? Image.file(
                  File(src),
                  fit: fit,
                  width: width,
                  height: height,
                  errorBuilder: (_, __, ___) => _ImageFallback(
                      width: width, height: height, radius: radius),
                )
              : CachedNetworkImage(
                  fit: fit,
                  width: width,
                  height: height,
                  imageUrl: src,
                  imageBuilder: (context, imageProvider) => Container(
                    decoration: BoxDecoration(
                      image: DecorationImage(
                        image: imageProvider,
                        fit: fit,
                      ),
                    ),
                  ),
                  placeholder: (context, url) => const Skeleton(),
                  errorWidget: (context, url, error) => _ImageFallback(
                    width: width,
                    height: height,
                    radius: radius,
                  ),
                ),
    );
  }
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback({this.width, this.height, required this.radius});

  final double? width;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F4F3),
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: const Icon(
        Icons.image_not_supported_outlined,
        color: Color(0xFF99A7A4),
        size: 34,
      ),
    );
  }
}
