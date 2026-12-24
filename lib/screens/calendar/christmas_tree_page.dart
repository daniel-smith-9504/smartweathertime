import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/christmas_tree.dart';
import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import 'christmas_tree_art.dart';

const _mint = Color(0xFF9EEFD3);
const _navy = Color(0xFF081B32);
const _panel = Color(0xFF0D2138);
const _muted = Color(0xFFA9C0D8);

class _DiscoverCardModel {
  const _DiscoverCardModel(
    this.title,
    this.style,
    this.top,
    this.likes,
    this.categories,
    this.tags,
  );
  final String title;
  final ChristmasTreeStyle style;
  final ChristmasTreeTop top;
  final int likes;
  final List<String> categories;
  final List<String> tags;
}

const List<_DiscoverCardModel> _discoverCards = [
  _DiscoverCardModel(
    '经典冬夜',
    ChristmasTreeStyle.forest,
    ChristmasTreeTop.wishingStar,
    49,
    ['圣诞节', '元旦'],
    ['节日仪式', '星空夜色'],
  ),
  _DiscoverCardModel(
    '极光星尘',
    ChristmasTreeStyle.moonlight,
    ChristmasTreeTop.goodnightMoon,
    82,
    ['圣诞节', '元旦'],
    ['星空夜色', '浪漫告白'],
  ),
  _DiscoverCardModel(
    '圣诞来信',
    ChristmasTreeStyle.purple,
    ChristmasTreeTop.wishingStar,
    62,
    ['圣诞节', '情人节'],
    ['浪漫告白', '星空夜色'],
  ),
  _DiscoverCardModel(
    '像素雪夜',
    ChristmasTreeStyle.mint,
    ChristmasTreeTop.wishingStar,
    33,
    ['圣诞节', '生日'],
    ['可爱萌宠', '互动创意'],
  ),
  _DiscoverCardModel(
    '圣夜织梦',
    ChristmasTreeStyle.iceBlue,
    ChristmasTreeTop.crystalSnowflake,
    103,
    ['元旦', '情人节'],
    ['信笺手写', '纪念计时'],
  ),
  _DiscoverCardModel(
    '暖金圣诞',
    ChristmasTreeStyle.warmGold,
    ChristmasTreeTop.redRibbon,
    57,
    ['春节', '元旦'],
    ['节日仪式', '纪念计时'],
  ),
  _DiscoverCardModel(
    '莓果甜梦',
    ChristmasTreeStyle.berry,
    ChristmasTreeTop.pearlBow,
    41,
    ['情人节', '生日'],
    ['浪漫告白', '可爱萌宠'],
  ),
  _DiscoverCardModel(
    '初雪松林',
    ChristmasTreeStyle.firstSnow,
    ChristmasTreeTop.wishingAngel,
    76,
    ['圣诞节', '春节'],
    ['信笺手写', '节日仪式'],
  ),
];

const _discoverCategories = ['全部', '圣诞节', '元旦', '春节', '情人节', '生日'];
const _discoverTags = [
  '浪漫告白',
  '信笺手写',
  '星空夜色',
  '纪念计时',
  '节日仪式',
  '互动创意',
  '可爱萌宠',
  '相册影集',
];

/// 「我的圣诞树」：按参考小程序的首页 / 发现 / 我的三页结构，可种树、换装、写祝福与复制分享。
class ChristmasTreePage extends StatefulWidget {
  const ChristmasTreePage({super.key});

  @override
  State<ChristmasTreePage> createState() => _ChristmasTreePageState();
}

class _ChristmasTreePageState extends State<ChristmasTreePage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _navy,
      body: ChristmasBackdrop(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(
                child: IndexedStack(
                  index: _tab,
                  children: [
                    _HomeTab(onGoTab: (i) => setState(() => _tab = i)),
                    _DiscoverTab(onGoTab: (i) => setState(() => _tab = i)),
                    _MyTab(onGoTab: (i) => setState(() => _tab = i)),
                  ],
                ),
              ),
              _TreeBottomNav(
                index: _tab,
                onTap: (i) => setState(() => _tab = i),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  const _HomeTab({required this.onGoTab});
  final ValueChanged<int> onGoTab;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final tree = app.christmasTree;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 22),
      physics: const BouncingScrollPhysics(),
      children: [
        const SizedBox(height: 4),
        const Center(
          child: Text(
            'C H R I S T M A S   2 0 2 6',
            style: TextStyle(
              color: Color(0xCCD7E7F7),
              fontSize: 11.5,
              letterSpacing: 2.2,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              '❧',
              style: TextStyle(color: Color(0xFFFFE08A), fontSize: 24),
            ),
            const SizedBox(width: 10),
            Text(
              tree == null ? '我的圣诞树' : tree.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 27,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
                shadows: [Shadow(color: Color(0x88FFD166), blurRadius: 16)],
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              '☙',
              style: TextStyle(color: Color(0xFFFFE08A), fontSize: 24),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (tree == null) ...[
          SizedBox(
            height: 360,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // 悬挂装饰与星光的空场景
                Positioned(top: 28, left: 66, child: _float('🔔', 30)),
                Positioned(top: 62, right: 78, child: _float('🔔', 26)),
                Positioned(top: 112, left: 106, child: _float('🎁', 25)),
                Positioned(top: 132, right: 112, child: _float('🎀', 24)),
                Positioned(top: 190, left: 56, child: _float('🍬', 23)),
                Positioned(top: 200, right: 62, child: _float('❄️', 22)),
                Positioned(top: 250, left: 130, child: _float('🦌', 26)),
                Positioned(top: 252, right: 132, child: _float('🎄', 24)),
                Positioned(
                  top: 20,
                  child: Container(
                    width: 82,
                    height: 82,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const RadialGradient(
                        colors: [Color(0xAAFFE9A8), Colors.transparent],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0x66FFD166),
                          blurRadius: 40,
                          spreadRadius: 6,
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const _TwinkleStar(size: 56),
                  ),
                ),
                Positioned(
                  bottom: 10,
                  left: 0,
                  right: 0,
                  child: Column(
                    children: [
                      const Text(
                        '种下一棵属于你的树',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '把心愿挂上树梢，等一场雪落下',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.78),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _MintButton(
            icon: Icons.add_rounded,
            label: '种下我的圣诞树',
            onTap: () => openTreeDecorate(context),
          ),
          const SizedBox(height: 10),
          Center(
            child: TextButton.icon(
              onPressed: () => onGoTab(1),
              icon: const Icon(Icons.explore_outlined, color: _muted, size: 17),
              label: const Text(
                '去发现看看别人的圣诞树',
                style: TextStyle(
                  color: _muted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ] else ...[
          SizedBox(
            height: 392,
            child: Stack(
              fit: StackFit.expand,
              children: [
                PaintedChristmasTree(
                  style: tree.style,
                  top: tree.top,
                  height: 392,
                ),
                Positioned(
                  left: 4,
                  top: 10,
                  child: _OverlayAction(
                    icon: '👕',
                    label: '换装',
                    onTap: () => openTreeDecorate(context, existing: tree),
                  ),
                ),
                Positioned(
                  right: 4,
                  top: 10,
                  child: _OverlayAction(
                    icon: '✨',
                    label: '新款搭配',
                    onTap: () {
                      final next =
                          ChristmasTreeStyle.values[(tree.style.index + 1) %
                              ChristmasTreeStyle.values.length];
                      openTreeDecorate(
                        context,
                        existing: tree,
                        initialStyle: next,
                        isNewLook: true,
                      );
                    },
                  ),
                ),
                Positioned(
                  right: 4,
                  top: 62,
                  child: _OverlayAction(
                    icon: '📷',
                    label: '珍藏此刻',
                    onTap: () => _showMomentSheet(context, app, tree),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Center(
            child: Text(
              '· No. ${tree.treeNo} ·',
              style: const TextStyle(
                color: Color(0xDDD7E7F7),
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              '${tree.wishCount} 份祝福 · 共 ${tree.wishWordCount} 字',
              style: const TextStyle(
                color: _muted,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showWishSheet(context, app),
                  icon: const Icon(Icons.favorite_outline_rounded, size: 18),
                  label: const Text(
                    '写一条祝福',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Color(0x55FFFFFF)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _copyShareText(context, tree),
                  icon: const Icon(Icons.ios_share_rounded, size: 17),
                  label: const Text(
                    '分享给好友',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Color(0x55FFFFFF)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _MintButton(
            icon: Icons.design_services_rounded,
            label: '装扮我的圣诞树',
            onTap: () => openTreeDecorate(context, existing: tree),
          ),
        ],
      ],
    );
  }

  Widget _float(String emoji, double size) => Opacity(
    opacity: 0.92,
    child: Text(
      emoji,
      style: TextStyle(
        fontSize: size,
        shadows: const [Shadow(color: Colors.black54, blurRadius: 12)],
      ),
    ),
  );
}

class _DiscoverTab extends StatefulWidget {
  const _DiscoverTab({required this.onGoTab});
  final ValueChanged<int> onGoTab;

  @override
  State<_DiscoverTab> createState() => _DiscoverTabState();
}

class _DiscoverTabState extends State<_DiscoverTab> {
  String _category = '全部';
  String? _tag;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cards = _discoverCards.where((c) {
      if (_category != '全部' && !c.categories.contains(_category)) return false;
      if (_tag != null && !c.tags.contains(_tag)) return false;
      return true;
    }).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 18),
      physics: const BouncingScrollPhysics(),
      children: [
        const Center(
          child: Text(
            '❧  发现  ☙',
            style: TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.w800,
              letterSpacing: 2,
              shadows: [Shadow(color: Color(0x88FFD166), blurRadius: 12)],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 34,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _discoverCategories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 18),
            itemBuilder: (_, i) {
              final c = _discoverCategories[i];
              final active = c == _category;
              return GestureDetector(
                onTap: () => setState(() => _category = c),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      c,
                      style: TextStyle(
                        color: active ? Colors.white : const Color(0xCCBFD3E8),
                        fontSize: 14.5,
                        fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: active ? 22 : 0,
                      height: 2.5,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE08A),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 66,
          child: GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 7,
              crossAxisSpacing: 7,
              childAspectRatio: 2.65,
            ),
            itemCount: _discoverTags.length,
            itemBuilder: (_, i) {
              final tag = _discoverTags[i];
              final active = _tag == tag;
              return GestureDetector(
                onTap: () => setState(() => _tag = active ? null : tag),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active
                        ? _mint.withValues(alpha: 0.22)
                        : const Color(0x33132644),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: active ? _mint : const Color(0x33FFFFFF),
                    ),
                  ),
                  child: Text(
                    tag,
                    style: TextStyle(
                      color: active ? _mint : const Color(0xFFD6E4F3),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        if (cards.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 60),
            child: Center(
              child: Text(
                '这个分类暂时还没有款式，换一个看看吧',
                style: TextStyle(color: _muted, fontSize: 13),
              ),
            ),
          )
        else
          GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: cards.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.72,
            ),
            itemBuilder: (_, i) => _DiscoverCard(
              model: cards[i],
              onTap: () => openTreeDecorate(
                context,
                existing: app.christmasTree,
                initialStyle: cards[i].style,
                initialTop: cards[i].top,
                initialName: app.christmasTree?.name ?? '',
                isNewLook: app.christmasTree != null,
              ),
            ),
          ),
      ],
    );
  }
}

class _DiscoverCard extends StatelessWidget {
  const _DiscoverCard({required this.model, required this.onTap});
  final _DiscoverCardModel model;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0x88102644),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0x33FFFFFF)),
        ),
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(
          builder: (context, box) {
            final thumbH = box.maxHeight - 46;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  height: thumbH,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      TreeStyleThumb(
                        style: model.style,
                        top: model.top,
                        size: Size(box.maxWidth, thumbH),
                      ),
                      Positioned(
                        right: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xAA081B32),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '同款',
                            style: TextStyle(
                              color: _mint,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          model.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.people_alt_outlined,
                        size: 12,
                        color: _muted,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '${model.likes}',
                        style: const TextStyle(
                          color: _muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MyTab extends StatelessWidget {
  const _MyTab({required this.onGoTab});
  final ValueChanged<int> onGoTab;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final tree = app.christmasTree;
    if (tree == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('⛄', style: TextStyle(fontSize: 56)),
              const SizedBox(height: 12),
              const Text(
                '你还没有自己的圣诞树',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                '去种下一棵属于你的树，把心愿写进雪夜里。',
                textAlign: TextAlign.center,
                style: TextStyle(color: _muted, fontSize: 12.5, height: 1.5),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: 220,
                child: _MintButton(
                  icon: Icons.add_rounded,
                  label: '去种树',
                  onTap: () => onGoTab(0),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      physics: const BouncingScrollPhysics(),
      children: [
        const Center(
          child: Text(
            '我的圣诞树',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0x99112746),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0x33FFFFFF)),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: TreeStyleThumb(
                  style: tree.style,
                  top: tree.top,
                  size: const Size(82, 94),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tree.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'No. ${tree.treeNo} · ${tree.createdAt.year}.${tree.createdAt.month.toString().padLeft(2, '0')}.${tree.createdAt.day.toString().padLeft(2, '0')}',
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _ChipText('🌲 ${tree.style.label}'),
                        _ChipText('${tree.top.emoji} ${tree.top.label}'),
                        _ChipText('💌 ${tree.wishCount} 份祝福'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => openTreeDecorate(context, existing: tree),
                icon: const Icon(Icons.brush_rounded, size: 17),
                label: const Text(
                  '换装',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Color(0x55FFFFFF)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _showWishSheet(context, app),
                icon: const Icon(Icons.favorite_outline_rounded, size: 17),
                label: const Text(
                  '写祝福',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Color(0x55FFFFFF)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => _copyShareText(context, tree),
            icon: const Icon(Icons.ios_share_rounded, size: 17),
            label: const Text(
              '复制分享文案',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: _mint,
              foregroundColor: _navy,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            const Text(
              '树上的祝福',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Spacer(),
            Text(
              '${tree.wishCount} 条',
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (tree.wishes.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
            decoration: BoxDecoration(
              color: const Color(0x55102746),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0x22FFFFFF)),
            ),
            child: const Center(
              child: Text(
                '树上还空空的，写下第一条祝福吧 ✨',
                style: TextStyle(color: _muted, fontSize: 12.5),
              ),
            ),
          )
        else
          for (final w in tree.wishes.reversed)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
              decoration: BoxDecoration(
                color: const Color(0x77112746),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0x22FFFFFF)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('💌', style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      w.text,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        height: 1.45,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${w.createdAt.month}/${w.createdAt.day}',
                    style: const TextStyle(color: _muted, fontSize: 10.5),
                  ),
                ],
              ),
            ),
        const SizedBox(height: 14),
        Center(
          child: TextButton.icon(
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('重新种一棵圣诞树？'),
                  content: const Text('当前这棵树和树上的祝福会被清空，可以吗？'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: const Text('再想想'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: const Text('重新种树'),
                    ),
                  ],
                ),
              );
              if (ok == true) {
                await app.deleteChristmasTree();
                onGoTab(0);
              }
            },
            icon: const Icon(Icons.refresh_rounded, size: 16, color: _muted),
            label: const Text(
              '重新种一棵',
              style: TextStyle(color: _muted, fontSize: 12.5),
            ),
          ),
        ),
      ],
    );
  }
}

class _ChipText extends StatelessWidget {
  const _ChipText(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0x33FFFFFF),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFFE4EFFA),
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _OverlayAction extends StatelessWidget {
  const _OverlayAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final String icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xAA0A1E38),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0x55FFFFFF)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(icon, style: const TextStyle(fontSize: 13)),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MintButton extends StatelessWidget {
  const _MintButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 21, color: _navy),
        label: Text(
          label,
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w800,
            color: _navy,
          ),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: _mint,
          foregroundColor: _navy,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
      ),
    );
  }
}

class _TreeBottomNav extends StatelessWidget {
  const _TreeBottomNav({required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    const items = [('🎄', '首页'), ('🧭', '发现'), ('⛄', '我的')];
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 4, 20, 10),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xCC0B2340),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: const Color(0x44FFFFFF)),
        ),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTap(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: index == i
                          ? const Color(0x3378D7C3)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(22),
                      border: index == i
                          ? Border.all(color: _mint.withValues(alpha: 0.7))
                          : null,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(items[i].$1, style: const TextStyle(fontSize: 18)),
                        const SizedBox(height: 1),
                        Text(
                          items[i].$2,
                          style: TextStyle(
                            color: index == i ? _mint : const Color(0xFFD4E4F4),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TwinkleStar extends StatelessWidget {
  const _TwinkleStar({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.square(size), painter: _StarPainter());
  }
}

class _StarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final star = Path();
    for (var i = 0; i < 10; i++) {
      final rr = i.isEven ? r : r * 0.44;
      final a = -math.pi / 2 + i * math.pi / 5;
      final p = Offset(c.dx + math.cos(a) * rr, c.dy + math.sin(a) * rr);
      if (i == 0) {
        star.moveTo(p.dx, p.dy);
      } else {
        star.lineTo(p.dx, p.dy);
      }
    }
    star.close();
    canvas.drawPath(
      star,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF7D1), Color(0xFFFFC857), Color(0xFFE59A2F)],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant _StarPainter old) => false;
}

// ---------------- 弹层：祝福 / 珍藏 ----------------

Future<void> _showWishSheet(BuildContext context, AppState app) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _WishSheet(app: app),
  );
}

class _WishSheet extends StatefulWidget {
  const _WishSheet({required this.app});
  final AppState app;

  @override
  State<_WishSheet> createState() => _WishSheetState();
}

class _WishSheetState extends State<_WishSheet> {
  final TextEditingController _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await widget.app.addChristmasWish(text);
    if (mounted) navigator.pop();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('祝福已经挂上圣诞树 ✨'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Material(
        color: _panel,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '写一条祝福挂上树',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _ctrl,
                  maxLength: 50,
                  maxLines: 3,
                  minLines: 2,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: '愿新的一年，所愿皆所得…',
                    hintStyle: const TextStyle(color: Color(0xFF7F9BB8)),
                    filled: true,
                    fillColor: const Color(0x88102746),
                    counterStyle: const TextStyle(color: _muted),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.favorite_rounded, size: 18),
                    label: const Text(
                      '挂上圣诞树',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: _mint,
                      foregroundColor: _navy,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _showMomentSheet(
  BuildContext context,
  AppState app,
  ChristmasTreeConfig tree,
) async {
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      decoration: const BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            '珍藏此刻',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: TreeStyleThumb(
              style: tree.style,
              top: tree.top,
              size: const Size(128, 146),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '「${tree.name}」',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '种于 ${tree.createdAt.year}年${tree.createdAt.month}月${tree.createdAt.day}日 · No. ${tree.treeNo}',
            style: const TextStyle(color: _muted, fontSize: 12),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {
                _copyShareText(context, tree);
                Navigator.of(ctx).pop();
              },
              icon: const Icon(Icons.ios_share_rounded, size: 17),
              label: const Text(
                '复制分享文案',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: _mint,
                foregroundColor: _navy,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

Future<void> _copyShareText(
  BuildContext context,
  ChristmasTreeConfig tree,
) async {
  final text =
      '我在晴时种下了一棵圣诞树「${tree.name}」🎄\n'
      '树身：${tree.style.label} · 树顶：${tree.top.label} · No. ${tree.treeNo}\n'
      '${tree.wishCount > 0 ? '树上挂着 ${tree.wishCount} 份祝福，' : ''}平安夜快乐，愿所愿皆所得 ✨';
  try {
    await Clipboard.setData(ClipboardData(text: text));
  } catch (_) {}
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('分享文案已复制，可以粘贴发给好友啦'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

// ---------------- 装扮我的圣诞树 ----------------

Future<void> openTreeDecorate(
  BuildContext context, {
  ChristmasTreeConfig? existing,
  ChristmasTreeStyle? initialStyle,
  ChristmasTreeTop? initialTop,
  String? initialName,
  bool isNewLook = false,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => TreeDecoratePage(
        existing: existing,
        initialStyle: initialStyle,
        initialTop: initialTop,
        initialName: initialName,
        isNewLook: isNewLook,
      ),
    ),
  );
}

class TreeDecoratePage extends StatefulWidget {
  const TreeDecoratePage({
    super.key,
    this.existing,
    this.initialStyle,
    this.initialTop,
    this.initialName,
    this.isNewLook = false,
  });
  final ChristmasTreeConfig? existing;
  final ChristmasTreeStyle? initialStyle;
  final ChristmasTreeTop? initialTop;
  final String? initialName;
  final bool isNewLook;

  @override
  State<TreeDecoratePage> createState() => _TreeDecoratePageState();
}

class _TreeDecoratePageState extends State<TreeDecoratePage> {
  late final TextEditingController _name;
  late ChristmasTreeStyle _style;
  late ChristmasTreeTop _top;
  int _scene = 0;
  bool _saving = false;
  bool _nameError = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: widget.initialName ?? e?.name ?? '');
    _style = widget.initialStyle ?? e?.style ?? ChristmasTreeStyle.firstSnow;
    _top = widget.initialTop ?? e?.top ?? ChristmasTreeTop.wishingStar;
    _scene = _style.index % treeSceneTabs.length;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('先给圣诞树起个名字'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    setState(() {
      _saving = true;
      _nameError = false;
    });
    final app = AppScope.read(context);
    final e = widget.existing;
    final tree = e != null
        ? e.copyWith(name: name, style: _style, top: _top)
        : ChristmasTreeConfig(
            name: name,
            style: _style,
            top: _top,
            treeNo: ChristmasTreeConfig.generateTreeNo(DateTime.now()),
            createdAt: DateTime.now(),
          );
    await app.saveChristmasTree(tree);
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(e == null ? '圣诞树已经种好啦 🎄' : '装扮已保存 ✨'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.existing;
    return Scaffold(
      backgroundColor: _navy,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // 顶栏
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      const Text(
                        '❧',
                        style: TextStyle(
                          color: Color(0xFFFFE08A),
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        widget.isNewLook ? '新款搭配' : '装扮我的圣诞树',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        '☙',
                        style: TextStyle(
                          color: Color(0xFFFFE08A),
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  const Padding(
                    padding: EdgeInsets.only(right: 14),
                    child: Text('🎵', style: TextStyle(fontSize: 20)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 16),
                physics: const BouncingScrollPhysics(),
                children: [
                  // 树名
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: const Color(0x88102644),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _nameError
                            ? const Color(0xFFFF8A80)
                            : const Color(0x44FFFFFF),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Text(
                          '树名',
                          style: TextStyle(
                            color: _mint,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _name,
                            maxLength: 16,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                            decoration: const InputDecoration(
                              hintText: '给你的树起个名字',
                              hintStyle: TextStyle(
                                color: Color(0xFF88A4C0),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                              ),
                              border: InputBorder.none,
                              counterText: '',
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(
                                vertical: 13,
                              ),
                            ),
                            onChanged: (_) {
                              if (_nameError)
                                setState(() => _nameError = false);
                              setState(() {});
                            },
                          ),
                        ),
                        Text(
                          '${_name.text.runes.length}/16',
                          style: const TextStyle(color: _muted, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  // 实时预览
                  PaintedChristmasTree(
                    style: _style,
                    top: _top,
                    scene: _scene,
                    height: 318,
                  ),
                  // 装扮面板
                  Container(
                    decoration: BoxDecoration(
                      color: _panel,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: const Color(0x33FFFFFF)),
                    ),
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 42,
                            height: 4,
                            decoration: BoxDecoration(
                              color: const Color(0x66FFFFFF),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF163253),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              const SizedBox(width: 4),
                              const Text(
                                '场景',
                                style: TextStyle(
                                  color: _muted,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Wrap(
                                  spacing: 4,
                                  children: [
                                    for (
                                      var i = 0;
                                      i < treeSceneTabs.length;
                                      i++
                                    )
                                      GestureDetector(
                                        onTap: () => setState(() => _scene = i),
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 160,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _scene == i
                                                ? _mint
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(
                                              11,
                                            ),
                                          ),
                                          child: Text(
                                            treeSceneTabs[i],
                                            style: TextStyle(
                                              color: _scene == i
                                                  ? _navy
                                                  : const Color(0xFFD6E4F3),
                                              fontSize: 12.5,
                                              fontWeight: _scene == i
                                                  ? FontWeight.w800
                                                  : FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          '树身',
                          style: TextStyle(
                            color: _mint,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: ChristmasTreeStyle.values.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 4,
                                mainAxisSpacing: 8,
                                crossAxisSpacing: 8,
                                childAspectRatio: 0.82,
                              ),
                          itemBuilder: (_, i) {
                            final s = ChristmasTreeStyle.values[i];
                            final active = s == _style;
                            return GestureDetector(
                              onTap: () => setState(() => _style = s),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF132B48),
                                  borderRadius: BorderRadius.circular(13),
                                  border: Border.all(
                                    color: active
                                        ? _mint
                                        : const Color(0x22FFFFFF),
                                    width: active ? 2 : 1,
                                  ),
                                  boxShadow: active
                                      ? [
                                          BoxShadow(
                                            color: _mint.withValues(
                                              alpha: 0.18,
                                            ),
                                            blurRadius: 10,
                                          ),
                                        ]
                                      : null,
                                ),
                                padding: const EdgeInsets.fromLTRB(4, 6, 4, 5),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: TreeStyleThumb(
                                        style: s,
                                        top: _top,
                                        size: const Size(50, 54),
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      s.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: active
                                            ? _mint
                                            : const Color(0xFFE4EFFA),
                                        fontSize: 10.5,
                                        fontWeight: active
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          '树顶',
                          style: TextStyle(
                            color: _mint,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: ChristmasTreeTop.values.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                mainAxisSpacing: 8,
                                crossAxisSpacing: 8,
                                childAspectRatio: 2.55,
                              ),
                          itemBuilder: (_, i) {
                            final t = ChristmasTreeTop.values[i];
                            final active = t == _top;
                            return GestureDetector(
                              onTap: () => setState(() => _top = t),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                decoration: BoxDecoration(
                                  color: active
                                      ? const Color(0xFF1B4A57)
                                      : const Color(0xFF132B48),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: active
                                        ? _mint
                                        : const Color(0x22FFFFFF),
                                    width: active ? 2 : 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      t.emoji,
                                      style: const TextStyle(fontSize: 17),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      t.label,
                                      style: TextStyle(
                                        color: active
                                            ? _mint
                                            : const Color(0xFFE4EFFA),
                                        fontSize: 12,
                                        fontWeight: active
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // 底部保存按钮
            Container(
              color: _navy,
              padding: EdgeInsets.fromLTRB(
                18,
                8,
                18,
                12 + MediaQuery.paddingOf(context).bottom,
              ),
              child: SizedBox(
                height: 52,
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: _navy,
                          ),
                        )
                      : Icon(
                          e == null ? Icons.park_rounded : Icons.check_rounded,
                          size: 20,
                          color: _navy,
                        ),
                  label: Text(
                    _saving ? '正在保存…' : (e == null ? '种下这棵树' : '保存装扮'),
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: _navy,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: _mint,
                    foregroundColor: _navy,
                    disabledBackgroundColor: _mint.withValues(alpha: 0.55),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
