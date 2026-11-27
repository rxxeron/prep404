import '../repositories/app_bootstrap_repository.dart';

/// Model representing an official Prep404 community or social channel
/// Loaded 100% dynamically via `/api/v1/app/bootstrap` with zero hardcoded links.
class CommunityLink {
  final String id;
  final String platform;
  final String title;
  final String description;
  final String url;
  final String iconName;
  final int sortOrder;
  final bool isActive;

  const CommunityLink({
    required this.id,
    required this.platform,
    required this.title,
    required this.description,
    required this.url,
    required this.iconName,
    this.sortOrder = 0,
    this.isActive = true,
  });

  factory CommunityLink.fromJson(Map<String, dynamic> json) {
    return CommunityLink(
      id: json['id']?.toString() ?? '',
      platform: json['platform']?.toString() ?? 'other',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      url: json['url']?.toString() ?? '',
      iconName: json['icon_name']?.toString() ??
          json['iconName']?.toString() ??
          json['platform']?.toString() ??
          'other',
      sortOrder: (json['sort_order'] ?? json['sortOrder'] as num?)?.toInt() ?? 0,
      isActive: (json['is_active'] ?? json['isActive']) as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'platform': platform,
      'title': title,
      'description': description,
      'url': url,
      'icon_name': iconName,
      'sort_order': sortOrder,
      'is_active': isActive,
    };
  }

  /// Dynamically backed by the server bootstrap cache (zero hardcoded social links).
  static List<CommunityLink> get defaultLinks =>
      AppBootstrapRepository().communityLinks;
}
