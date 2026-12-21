import 'package:flutter/material.dart';

/// Someone's picture, or their initial when there is none or it can't load.
class PersonAvatar extends StatelessWidget {
  final String? url;
  final String name;
  final double size;
  const PersonAvatar({super.key, this.url, required this.name, this.size = 40});

  @override
  Widget build(BuildContext context) {
    final letter = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      color: const Color(0xFF542747),
      child: Text(
        name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase(),
        textScaler: TextScaler.noScaling,
        style: TextStyle(
            fontSize: size * 0.42,
            fontWeight: FontWeight.w800,
            color: Colors.white),
      ),
    );
    return ExcludeSemantics(
      child: ClipOval(
        child: url == null
            ? letter
            : Image.network(url!,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => letter),
      ),
    );
  }
}
