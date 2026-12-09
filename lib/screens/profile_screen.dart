import 'dart:io';
import 'package:flutter/material.dart';
import '../data.dart';
import '../models.dart';
import '../repository.dart';
import 'detail_screen.dart';
import 'post_ad_screen.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback onRefreshNeeded;
  const ProfileScreen({super.key, required this.onRefreshNeeded});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _repo = AnnouncementRepository();
  List<Announcement> _mine = [];
  Set<String> _favs = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final ads = await _repo.loadAll();
    final favs = await _repo.loadFavorites();
    if (!mounted) return;
    setState(() {
      _mine = ads.where((a) => a.isMine).toList();
      _favs = favs;
      _loading = false;
    });
  }

  Future<void> _openPost() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const PostAdScreen()),
    );
    if (created == true) {
      await _load();
      widget.onRefreshNeeded();
    }
  }

  Future<void> _openDetail(Announcement a) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DetailScreen(announcement: a)),
    );
    await _load();
    widget.onRefreshNeeded();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // En-tête profil utilisateur
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFF6B35), Color(0xFFFF3D71)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Text('👤', style: TextStyle(fontSize: 32)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Mon Compte Vendora',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Algérie • ${_mine.length} annonce(s) publiée(s)',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Statistiques rapides
          Row(
            children: [
              Expanded(
                child: _statCard(
                  'Mes annonces',
                  '${_mine.length}',
                  Icons.store_mall_directory_outlined,
                  const Color(0xFF2A9D8F),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _statCard(
                  'Favoris',
                  '${_favs.length}',
                  Icons.favorite_border,
                  const Color(0xFFFF3D71),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Bouton publier une annonce
          FilledButton.icon(
            onPressed: _openPost,
            icon: const Icon(Icons.add),
            label: const Text('Publier une nouvelle annonce'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFF6B35),
              minimumSize: const Size.fromHeight(50),
            ),
          ),
          const SizedBox(height: 24),

          // Liste "Mes annonces"
          const Text(
            'Mes annonces publiées',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          if (_mine.isEmpty)
            Container(
              padding: const EdgeInsets.all(32),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  Icon(Icons.inbox_outlined, size: 48, color: Colors.grey.shade400),
                  const SizedBox(height: 12),
                  Text(
                    'Aucune annonce publiée pour le moment',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
            ..._mine.map((a) => _buildMyAdCard(a)),

          const SizedBox(height: 24),
          // Info version
          Center(
            child: Text(
              'Vendora v1.0.0 • Fait avec ❤️ en Algérie',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            offset: const Offset(0, 2),
            blurRadius: 6,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMyAdCard(Announcement a) {
    final cat = categoryById(a.categoryId);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openDetail(a),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: a.photoPaths.isNotEmpty
                    ? Image.file(
                        File(a.photoPaths.first),
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _fallbackThumb(cat),
                      )
                    : _fallbackThumb(cat),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      a.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatPrice(a.price),
                      style: const TextStyle(
                        color: Color(0xFFFF6B35),
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${a.city} • ${a.timeAgo}',
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fallbackThumb(Category cat) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: cat.color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: Text(cat.icon, style: const TextStyle(fontSize: 26)),
    );
  }
}
