import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'services/dc_api.dart';
import 'game/formation.dart';
import 'game/solo_match_engine.dart';
import 'game/skill_loadout_screen.dart';
import 'widgets/football_3d_view.dart';
import 'football_dc_wv/football_dc_wv_app.dart';

const ink = Color(0xff071512),
    panel = Color(0xff10231e),
    lime = Color(0xffc7f36b),
    muted = Color(0xff9aaba3);
bool _vietnamese = false;
String tr(String english) {
  if (!_vietnamese) return english;
  return const <String, String>{
        'Play': 'Chơi',
        'Clubs': 'Câu lạc bộ',
        'Community': 'Cộng đồng',
        'Rankings': 'Xếp hạng',
        'Guide': 'Hướng dẫn',
        'Sign in': 'Đăng nhập',
        'Sign out': 'Đăng xuất',
        'Play as guest': 'Chơi với tư cách khách',
        'Display name': 'Tên hiển thị',
        'Email or username': 'Email hoặc tên đăng nhập',
        'Password': 'Mật khẩu',
        'Country code': 'Mã quốc gia',
        'Country': 'Quốc gia',
        'Cancel': 'Hủy',
        'Continue': 'Tiếp tục',
        'Create account': 'Tạo tài khoản',
        'Username': 'Tên đăng nhập',
        'Email': 'Email',
        'Register': 'Đăng ký',
        'MATCHDAY': 'NGÀY THI ĐẤU',
        'GUEST PLAYER': 'NGƯỜI CHƠI KHÁCH',
        'Solo match': 'Đấu đơn',
        'Quick kickoff against AI': 'Đá nhanh với AI',
        'Private room': 'Phòng riêng',
        'Create or join a friend': 'Tạo phòng hoặc tham gia cùng bạn',
        'Match history': 'Lịch sử trận đấu',
        'Recent results and stats': 'Kết quả và thống kê gần đây',
        'Admin tools': 'Công cụ quản trị',
        'Manage club kits and stadium ads':
            'Quản lý trang phục và quảng cáo sân',
        'Player skills': 'Kỹ năng cầu thủ',
        'Choose player abilities': 'Chọn khả năng cho cầu thủ',
        'SET UP MATCH': 'THIẾT LẬP TRẬN ĐẤU',
        'Your club': 'Câu lạc bộ của bạn',
        'Your formation': 'Sơ đồ của bạn',
        'AI formation': 'Sơ đồ AI',
        'Opponent': 'Đối thủ',
        'AI difficulty': 'Độ khó AI',
        'Match length': 'Thời lượng trận',
        'Beginner': 'Người mới',
        'Amateur': 'Nghiệp dư',
        'Semi-pro': 'Bán chuyên',
        'Professional': 'Chuyên nghiệp',
        'Legendary': 'Huyền thoại',
        '2 minutes': '2 phút',
        '4 minutes': '4 phút',
        '6 minutes': '6 phút',
        'KICK OFF': 'BẮT ĐẦU',
        'Room code (blank to create)': 'Mã phòng (để trống để tạo mới)',
        'CLUB DIRECTORY': 'DANH SÁCH CÂU LẠC BỘ',
        'Pick your colors.': 'Chọn màu sắc của bạn.',
        'THE COMMUNITY': 'CỘNG ĐỒNG',
        'Find your next rival.': 'Tìm đối thủ tiếp theo.',
        'Players online': 'Người chơi trực tuyến',
        'Live community presence': 'Hoạt động cộng đồng trực tiếp',
        'Realtime chat': 'Trò chuyện trực tiếp',
        'Connected using Socket.IO': 'Đã kết nối Socket.IO',
        'Live events will appear here as players connect.':
            'Sự kiện trực tiếp sẽ hiện tại đây khi người chơi kết nối.',
        'LEADERBOARD': 'BẢNG XẾP HẠNG',
        'Climb the table.': 'Vươn lên dẫn đầu.',
        'MATCH GUIDE': 'HƯỚNG DẪN TRẬN ĐẤU',
        'Simple controls. Big moments.':
            'Điều khiển đơn giản. Khoảnh khắc bùng nổ.',
        'Move': 'Di chuyển',
        'Pass': 'Chuyền bóng',
        'Shoot': 'Sút bóng',
        'Defend': 'Phòng thủ',
        'Controls': 'Điều khiển',
        'Got it': 'Đã hiểu',
        'Use the left stick to move. Tap RUN to sprint and PRESS to challenge the AI.':
            'Dùng cần trái để di chuyển. Nhấn CHẠY để tăng tốc và ÁP SÁT để tranh bóng với AI.',
        'Tap PASS to send the ball to a teammate.':
            'Nhấn CHUYỀN để chuyền bóng cho đồng đội.',
        'Tap PASS to find a teammate. THRU leads a runner, or slide tackles off the ball.':
            'Nhấn CHUYỀN để chuyền cho đồng đội. CHỌC KHE đón hướng chạy hoặc xoạc bóng khi phòng thủ.',
        'Hold SHOOT to charge power, release to strike.':
            'Giữ SÚT để tăng lực, thả ra để sút.',
        'Hold PRESS when close to the ball carrier to try to win possession.':
            'Giữ ÁP SÁT khi gần cầu thủ cầm bóng để giành lại bóng.',
        'THRU sends a leading pass; use it without the ball to slide tackle.':
            'CHỌC KHE chuyền bóng đón hướng chạy; khi không có bóng sẽ xoạc để tranh bóng.',
        'QUICK MATCH': 'TRẬN ĐẤU NHANH',
        'ONLINE MATCH': 'TRẬN ĐẤU TRỰC TUYẾN',
        'PAUSE': 'TẠM DỪNG',
        'RESUME': 'TIẾP TỤC',
        'PASS': 'CHUYỀN',
        'THRU': 'CHỌC KHE',
        'SHOT': 'SÚT',
        'RUN': 'CHẠY',
        'PRESS': 'ÁP SÁT',
        'MATCH SETTINGS': 'CÀI ĐẶT TRẬN ĐẤU',
        'Broadcast': 'Truyền hình',
        'Action zoom': 'Góc hành động',
        'Sound cues': 'Âm thanh',
        'Haptic feedback': 'Rung phản hồi',
        'Low power graphics': 'Đồ họa tiết kiệm pin',
        'Reduce field details for older phones':
            'Giảm chi tiết sân cho điện thoại đời cũ',
        'DONE': 'XONG',
        'FULL TIME': 'HẾT GIỜ',
        'HALF TIME': 'HẾT HIỆP MỘT',
        'GOAL!': 'VÀO!',
        'THROW IN': 'NÉM BIÊN',
        'GOAL KICK': 'PHÁT BÓNG LÊN',
        'CORNER KICK': 'PHẠT GÓC',
        'FREE KICK': 'ĐÁ PHẠT',
        'PENALTY KICK': 'ĐÁ PHẠT ĐỀN',
        'BACK TO MENU': 'VỀ MENU',
        'MENU': 'MENU',
        'REMATCH': 'ĐÁ LẠI',
        'Saved on this device': 'Đã lưu trên thiết bị này',
        'Saved to your account': 'Đã đồng bộ với tài khoản',
        'Shots': 'Cú sút',
        'Passes': 'Đường chuyền',
        'No data yet': 'Chưa có dữ liệu',
        'Final score': 'Tỷ số cuối cùng',
        'Camera': 'Góc quay',
        'You are the host': 'Bạn là chủ phòng',
        'Waiting for host to start': 'Đang chờ chủ phòng bắt đầu',
        'ROOM CODE': 'MÃ PHÒNG',
        'YOUR CLUB': 'CÂU LẠC BỘ CỦA BẠN',
        'PLAYERS': 'NGƯỜI CHƠI',
        'READY': 'SẴN SÀNG',
        'NOT READY': 'CHƯA SẴN SÀNG',
        'CANCEL READY': 'HỦY SẴN SÀNG',
        'READY UP': 'SẴN SÀNG',
        'START MATCH': 'BẮT ĐẦU TRẬN',
        'Share the room code with a friend. The lobby updates when they join.':
            'Chia sẻ mã phòng với bạn bè. Phòng sẽ cập nhật khi họ tham gia.',
        'Say hello to your football community.':
            'Hãy gửi lời chào đến cộng đồng bóng đá.',
        'Tackles': 'Pha tắc bóng',
        'Saves': 'Pha cứu thua',
        'Message your community': 'Nhắn tin cho cộng đồng',
        'Send a gift': 'Gửi quà',
        'Send': 'Gửi',
        'Edit kit': 'Sửa trang phục',
        'Primary color (hex)': 'Màu chính (hex)',
        'Secondary color (hex)': 'Màu phụ (hex)',
        'Save': 'Lưu',
        'STADIUM AD BOARDS': 'QUẢNG CÁO SÂN VẬN ĐỘNG',
        'CLUB KIT DESIGNER': 'THIẾT KẾ TRANG PHỤC',
        'ADMIN TOOLS': 'CÔNG CỤ QUẢN TRỊ',
        'Brand text': 'Tên thương hiệu'
      }[english] ??
      english;
}

const countryOptions = <(String, String)>[
  ('VN', 'Vietnam'),
  ('US', 'United States'),
  ('GB', 'United Kingdom'),
  ('FR', 'France'),
  ('DE', 'Germany'),
  ('ES', 'Spain'),
  ('IT', 'Italy'),
  ('JP', 'Japan'),
  ('KR', 'South Korea'),
  ('TH', 'Thailand'),
  ('ID', 'Indonesia'),
  ('MY', 'Malaysia'),
  ('SG', 'Singapore'),
  ('PH', 'Philippines'),
  ('BR', 'Brazil'),
  ('AR', 'Argentina'),
  ('AU', 'Australia'),
  ('CA', 'Canada')
];
Widget countryDropdown(String selected, ValueChanged<String?> onChanged) =>
    DropdownButtonFormField<String>(
      initialValue: countryOptions.any((country) => country.$1 == selected)
          ? selected
          : 'VN',
      decoration: InputDecoration(labelText: tr('Country')),
      items: countryOptions
          .map((country) => DropdownMenuItem(
              value: country.$1, child: Text('${country.$2} (${country.$1})')))
          .toList(),
      onChanged: onChanged,
    );
void main() => runApp(const FootballDcWvApp());

class DcFootballApp extends StatefulWidget {
  const DcFootballApp({super.key});
  @override
  State<DcFootballApp> createState() => _AppState();
}

class _AppState extends State<DcFootballApp> {
  bool vi = false;
  int tab = 0;
  String? user;
  String? userId;
  String countryCode = 'VN';
  bool isAdmin = false;
  bool busy = false;
  List<dynamic> clubs = [];
  List<dynamic> rankings = [];
  String error = '';
  Map<String, List<String>> skillByPosition = {};
  final api = DcApi.instance;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    vi = p.getBool('dc_vietnamese') ?? false;
    _vietnamese = vi;
    final t = p.getString('dc_token');
    final n = p.getString('dc_user');
    if (t != null) {
      api.token = t;
      user = n;
      try {
        final profile = (await api.get('/auth/me'))['user'];
        userId = profile?['id']?.toString();
        isAdmin = profile?['role'] == 'admin';
        countryCode = (profile?['countryCode'] ?? 'VN').toString();
        final skills = (await api.getSkillLoadout())['loadout']?['byPosition'];
        if (skills is Map) {
          skillByPosition = skills.map((key, value) => MapEntry(
              key.toString(),
              value is List
                  ? value.map((id) => id.toString()).toList()
                  : <String>[]));
        }
      } catch (_) {}
      api.connectSocket();
    }
    try {
      final r = await api.get('/clubs/summary');
      clubs = List.of(r['clubs'] ?? []);
    } catch (e) {
      error = e.toString();
    }
    try {
      final r = await api.get('/rankings');
      rankings = List.of(r['rankings'] ?? []);
    } catch (_) {}
    if (mounted) setState(() {});
  }

  Future<void> _toggleLanguage() async {
    setState(() {
      vi = !vi;
      _vietnamese = vi;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dc_vietnamese', vi);
  }

  Future<void> _auth({required bool guest}) async {
    final name = TextEditingController();
    final id = TextEditingController();
    final pass = TextEditingController();
    final country = TextEditingController(text: 'VN');
    final form = GlobalKey<FormState>();
    final res = await showDialog<Map<String, String>>(
        context: context,
        builder: (c) => AlertDialog(
                backgroundColor: panel,
                title: Text(tr(guest ? 'Play as guest' : 'Sign in'),
                    style: const TextStyle(color: Colors.white)),
                content: Form(
                    key: form,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      if (guest)
                        TextFormField(
                            controller: name,
                            decoration:
                                InputDecoration(labelText: tr('Display name'))),
                      if (!guest) ...[
                        TextFormField(
                            controller: id,
                            decoration: InputDecoration(
                                labelText: tr('Email or username'))),
                        TextFormField(
                            controller: pass,
                            obscureText: true,
                            decoration:
                                InputDecoration(labelText: tr('Password')))
                      ],
                      countryDropdown(country.text,
                          (value) => country.text = value ?? country.text)
                    ])),
                actions: [
                  if (!guest)
                    TextButton(
                        onPressed: () => Navigator.pop(c, {'register': 'yes'}),
                        child: Text(tr('Create account'))),
                  TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: Text(tr('Cancel'))),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, {
                            'name': name.text,
                            'id': id.text,
                            'pass': pass.text,
                            'country': country.text
                          }),
                      child: Text(tr('Continue')))
                ]));
    if (res == null) return;
    Map<String, String>? registration;
    if (res['register'] == 'yes') {
      final username = TextEditingController();
      final email = TextEditingController();
      final password = TextEditingController();
      final countryCode = TextEditingController(text: 'VN');
      registration = await showDialog<Map<String, String>>(
          context: context,
          builder: (c) => AlertDialog(
                backgroundColor: panel,
                title: Text(tr('Create account')),
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextField(
                      controller: username,
                      decoration: InputDecoration(labelText: tr('Username'))),
                  TextField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(labelText: tr('Email'))),
                  TextField(
                      controller: password,
                      obscureText: true,
                      decoration: InputDecoration(labelText: tr('Password'))),
                  countryDropdown(countryCode.text,
                      (value) => countryCode.text = value ?? countryCode.text),
                ]),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: Text(tr('Cancel'))),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, {
                            'username': username.text,
                            'email': email.text,
                            'password': password.text,
                            'country': countryCode.text
                          }),
                      child: Text(tr('Register')))
                ],
              ));
      if (registration == null) return;
    }
    setState(() => busy = true);
    try {
      final a = registration != null
          ? await api.register(
              registration['username'] ?? '',
              registration['email'] ?? '',
              registration['password'] ?? '',
              registration['country'] ?? 'VN')
          : guest
              ? await api.guest(res['name'] ?? '', res['country'] ?? 'VN')
              : await api.login(res['id'] ?? '', res['pass'] ?? '');
      api.token = a['accessToken'];
      user = (a['user']?['displayName'] ?? a['user']?['username'] ?? 'Player')
          .toString();
      userId = a['user']?['id']?.toString();
      countryCode = (a['user']?['countryCode'] ?? 'VN').toString();
      isAdmin = a['user']?['role'] == 'admin';
      final p = await SharedPreferences.getInstance();
      await p.setString('dc_token', api.token!);
      await p.setString('dc_user', user!);
      if (userId != null) await p.setString('dc_user_id', userId!);
      api.connectSocket();
    } catch (e) {
      _toast(e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _logout() async {
    api.signOut();
    final p = await SharedPreferences.getInstance();
    await p.remove('dc_token');
    await p.remove('dc_user');
    await p.remove('dc_user_id');
    userId = null;
    isAdmin = false;
    setState(() => user = null);
  }

  void _toast(String s) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            scaffoldBackgroundColor: ink,
            colorScheme: ColorScheme.fromSeed(
                seedColor: lime, brightness: Brightness.dark),
            textTheme: GoogleFonts.manropeTextTheme(ThemeData.dark().textTheme),
            inputDecorationTheme: const InputDecorationTheme(
                labelStyle: TextStyle(color: muted))),
        home: Scaffold(
          body: SafeArea(
              child: Column(children: [_top(), Expanded(child: _content())])),
          bottomNavigationBar: NavigationBar(
              backgroundColor: panel,
              indicatorColor: lime.withOpacity(.2),
              selectedIndex: tab,
              onDestinationSelected: (v) => setState(() => tab = v),
              destinations: [
                NavigationDestination(
                    icon: const Icon(Icons.sports_soccer), label: tr('Play')),
                NavigationDestination(
                    icon: const Icon(Icons.groups), label: tr('Clubs')),
                NavigationDestination(
                    icon: const Icon(Icons.forum_outlined),
                    label: tr('Community')),
                NavigationDestination(
                    icon: const Icon(Icons.emoji_events_outlined),
                    label: tr('Rankings')),
                NavigationDestination(
                    icon: const Icon(Icons.menu_book_outlined),
                    label: tr('Guide'))
              ]),
        ));
  }

  Widget _top() => Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 18, 8),
      child: Row(children: [
        Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
                color: lime, borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.sports_soccer, color: ink)),
        const SizedBox(width: 10),
        const Text('DC FOOTBALL',
            style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.3)),
        const Spacer(),
        IconButton(
            onPressed: _toggleLanguage,
            icon: Text(vi ? 'VI' : 'EN',
                style:
                    const TextStyle(fontWeight: FontWeight.w800, color: lime))),
        if (user == null)
          TextButton(
              onPressed: () => _auth(guest: false), child: Text(tr('Sign in')))
        else
          PopupMenuButton(
              onSelected: (v) {
                if (v == 'out') _logout();
              },
              itemBuilder: (_) => [
                    PopupMenuItem(
                        value: 'out', child: Text('${tr('Sign out')} · $user'))
                  ],
              child: const CircleAvatar(
                  backgroundColor: lime,
                  foregroundColor: ink,
                  child: Icon(Icons.person)))
      ]));
  Widget _content() => switch (tab) {
        0 => _home(),
        1 => _clubs(),
        2 => _community(),
        3 => _rankings(),
        _ => _guide()
      };
  Widget _home() =>
      ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 24), children: [
        Container(
            height: 208,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(25),
                gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xff286644),
                      Color(0xff0b211b),
                      Color(0xff10231e)
                    ])),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Spacer(),
              Text(vi ? 'SÂN CỎ CỦA BẠN' : 'YOUR PITCH. YOUR STORY.',
                  style: const TextStyle(
                      color: lime,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2)),
              const SizedBox(height: 8),
              Text(vi ? 'Vào trận ngay' : 'Ready for kickoff?',
                  style: const TextStyle(
                      fontSize: 28, fontWeight: FontWeight.w900)),
              const SizedBox(height: 12),
              FilledButton.icon(
                  onPressed: () => _play(),
                  icon: const Icon(Icons.play_arrow),
                  label: Text(vi ? 'ĐÁ NGAY' : 'PLAY NOW'))
            ])),
        const SizedBox(height: 22),
        Row(children: [
          Text(tr('MATCHDAY'),
              style: TextStyle(
                  fontSize: 12,
                  color: muted,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5)),
          const Spacer(),
          Text(user ?? 'GUEST PLAYER',
              style: const TextStyle(
                  color: lime, fontSize: 11, fontWeight: FontWeight.w800))
        ]),
        const SizedBox(height: 12),
        _action(Icons.bolt, 'Solo match', 'Quick kickoff against AI', _play),
        _action(Icons.vpn_key, 'Private room', 'Create or join a friend',
            () => _room()),
        _action(Icons.history, 'Match history', 'Recent results and stats',
            () => _history()),
        _action(Icons.auto_awesome, 'Player skills', 'Choose player abilities',
            _editSkills),
        if (isAdmin)
          _action(
              Icons.admin_panel_settings,
              'Admin tools',
              'Manage club kits and stadium ads',
              () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          AdminToolsScreen(api: api, clubs: clubs)))),
        if (error.isNotEmpty)
          Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text('Backend unavailable: $error',
                  style: const TextStyle(color: muted, fontSize: 12)))
      ]);
  Widget _action(IconData icon, String title, String sub, VoidCallback f) =>
      Card(
          color: panel,
          child: ListTile(
              leading: CircleAvatar(
                  backgroundColor: lime.withOpacity(.12),
                  child: Icon(icon, color: lime)),
              title: Text(tr(title),
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(tr(sub),
                  style: const TextStyle(color: muted, fontSize: 12)),
              trailing:
                  const Icon(Icons.arrow_forward_ios, size: 15, color: lime),
              onTap: f));
  Future<void> _play() async {
    if (user == null) {
      await _auth(guest: true);
      if (user == null || !mounted) return;
    }
    final eligibleHomeClubs = clubs
        .where((club) => club['countryCode']?.toString() == countryCode)
        .toList();
    final homeChoices =
        eligibleHomeClubs.isNotEmpty ? eligibleHomeClubs : clubs;
    String? homeClub =
        homeChoices.isNotEmpty ? homeChoices.first['id']?.toString() : null;
    String? awayClub = clubs.length > 1 ? clubs[1]['id']?.toString() : homeClub;
    String homeFormation = '4-3-3';
    String awayFormation = '4-4-2';
    String difficulty = 'amateur';
    int duration = 2;
    final setup = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, update) => AlertDialog(
                backgroundColor: panel,
                title: Text(tr('SET UP MATCH')),
                content: SingleChildScrollView(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                  DropdownButtonFormField<String>(
                      initialValue: homeClub,
                      decoration: InputDecoration(labelText: tr('Your club')),
                      items: homeChoices
                          .map((c) => DropdownMenuItem<String>(
                              value: c['id'].toString(),
                              child: Text(c['name']?.toString() ?? 'Club')))
                          .toList(),
                      onChanged: (v) => update(() => homeClub = v)),
                  DropdownButtonFormField<String>(
                      initialValue: awayClub,
                      decoration: InputDecoration(labelText: tr('Opponent')),
                      items: clubs
                          .map((c) => DropdownMenuItem<String>(
                              value: c['id'].toString(),
                              child: Text(c['name']?.toString() ?? 'Club')))
                          .toList(),
                      onChanged: (v) => update(() => awayClub = v)),
                  DropdownButtonFormField<String>(
                      initialValue: homeFormation,
                      decoration:
                          InputDecoration(labelText: tr('Your formation')),
                      items: formations.keys
                          .map((formation) => DropdownMenuItem(
                              value: formation, child: Text(formation)))
                          .toList(),
                      onChanged: (v) =>
                          update(() => homeFormation = v ?? homeFormation)),
                  DropdownButtonFormField<String>(
                      initialValue: awayFormation,
                      decoration:
                          InputDecoration(labelText: tr('AI formation')),
                      items: formations.keys
                          .map((formation) => DropdownMenuItem(
                              value: formation, child: Text(formation)))
                          .toList(),
                      onChanged: (v) =>
                          update(() => awayFormation = v ?? awayFormation)),
                  DropdownButtonFormField<String>(
                      initialValue: difficulty,
                      decoration:
                          InputDecoration(labelText: tr('AI difficulty')),
                      items: [
                        DropdownMenuItem(
                            value: 'beginner', child: Text(tr('Beginner'))),
                        DropdownMenuItem(
                            value: 'amateur', child: Text(tr('Amateur'))),
                        DropdownMenuItem(
                            value: 'semi-pro', child: Text(tr('Semi-pro'))),
                        DropdownMenuItem(
                            value: 'professional',
                            child: Text(tr('Professional'))),
                        DropdownMenuItem(
                            value: 'legendary', child: Text(tr('Legendary')))
                      ],
                      onChanged: (v) =>
                          update(() => difficulty = v ?? difficulty)),
                  DropdownButtonFormField<int>(
                      initialValue: duration,
                      decoration:
                          InputDecoration(labelText: tr('Match length')),
                      items: [
                        DropdownMenuItem(
                            value: 2, child: Text(tr('2 minutes'))),
                        DropdownMenuItem(
                            value: 4, child: Text(tr('4 minutes'))),
                        DropdownMenuItem(value: 6, child: Text(tr('6 minutes')))
                      ],
                      onChanged: (v) => update(() => duration = v ?? duration)),
                ])),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: Text(tr('Cancel'))),
                  FilledButton(
                      onPressed: () => Navigator.pop(dialogContext, {
                            'home': homeClub,
                            'away': awayClub,
                            'homeFormation': homeFormation,
                            'awayFormation': awayFormation,
                            'difficulty': difficulty,
                            'duration': duration
                          }),
                      child: Text(tr('KICK OFF')))
                ],
              )),
    );
    if (setup == null || !mounted) return;
    final homeClubData = clubs.cast<Map>().firstWhere(
          (club) => club['id']?.toString() == setup['home']?.toString(),
          orElse: () => const <String, dynamic>{},
        );
    final playerOverall =
        (homeClubData['overallRating'] as num?)?.toDouble() ?? 75;
    final awayClubData = clubs.cast<Map>().firstWhere(
          (club) => club['id']?.toString() == setup['away']?.toString(),
          orElse: () => const <String, dynamic>{},
        );
    final awayOverall =
        (awayClubData['overallRating'] as num?)?.toDouble() ?? 75;
    List<Map<String, dynamic>> homeRoster = [];
    List<Map<String, dynamic>> awayRoster = [];
    try {
      final clubData = await Future.wait([
        api.getClub(setup['home'].toString()),
        api.getClub(setup['away'].toString()),
      ]);
      homeRoster = List<Map<String, dynamic>>.from(
          clubData[0]['club']?['players'] ?? const []);
      awayRoster = List<Map<String, dynamic>>.from(
          clubData[1]['club']?['players'] ?? const []);
    } catch (_) {
      // Keep the source engine's club rating fallback when roster fetch fails.
    }
    String? soloMatchId;
    try {
      final created = await api.createSoloMatch({
        'homeClubId': setup['home'],
        'awayClubId': setup['away'],
        'homeFormation': setup['homeFormation'],
        'awayFormation': setup['awayFormation'],
        'aiDifficulty': setup['difficulty'],
        'durationMinutes': setup['duration'],
      });
      soloMatchId = created['matchId']?.toString();
    } catch (_) {
      // Solo play remains available offline; the result is still saved locally.
    }
    if (!mounted) return;
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => GameScreen(
                  clubs: clubs,
                  api: api,
                  homeClubId: setup['home']?.toString(),
                  awayClubId: setup['away']?.toString(),
                  homeFormation: setup['homeFormation']?.toString() ?? '4-3-3',
                  awayFormation: setup['awayFormation']?.toString() ?? '4-4-2',
                  aiDifficulty: setup['difficulty']?.toString() ?? 'amateur',
                  durationMinutes: setup['duration'] as int? ?? 2,
                  skillByPosition: skillByPosition,
                  playerOverall: playerOverall,
                  awayOverall: awayOverall,
                  homeRoster: homeRoster,
                  awayRoster: awayRoster,
                  soloMatchId: soloMatchId,
                )));
  }

  Future<void> _editSkills() async {
    if (user == null) {
      await _auth(guest: true);
      if (user == null || !mounted) return;
    }
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => SkillLoadoutScreen(api: api, vietnamese: vi)));
    try {
      final skills = (await api.getSkillLoadout())['loadout']?['byPosition'];
      if (skills is Map && mounted) {
        setState(() => skillByPosition = skills.map((key, value) => MapEntry(
            key.toString(),
            value is List
                ? value.map((id) => id.toString()).toList()
                : <String>[])));
      }
    } catch (_) {}
  }

  Future<void> _room() async {
    if (user == null) {
      await _auth(guest: true);
      if (user == null) return;
    }
    final code = TextEditingController();
    final result = await showDialog<String>(
        context: context,
        builder: (c) => AlertDialog(
              backgroundColor: panel,
              title: Text(tr('Private room')),
              content: TextField(
                  controller: code,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                      labelText: tr('Room code (blank to create)'))),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c),
                    child: Text(tr('Cancel'))),
                FilledButton(
                    onPressed: () => Navigator.pop(c, code.text.trim()),
                    child: Text(tr('Continue')))
              ],
            ));
    if (result == null || !mounted) return;
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => RoomLobbyScreen(
                api: api,
                clubs: clubs,
                initialCode: result,
                userId: userId ?? '')));
  }

  Future<void> _history() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('dc_local_matches');
    final local =
        raw == null ? <dynamic>[] : (jsonDecode(raw) as List).reversed.toList();
    var remote = <dynamic>[];
    if (user != null) {
      try {
        remote = List.of((await api.get('/matches/history'))['history'] ?? []);
      } catch (e) {
        if (local.isEmpty) {
          _toast(e.toString());
          return;
        }
      }
    }
    if (!mounted) return;
    _listDialog('Match history', [...remote, ...local]);
  }

  void _listDialog(String title, List rows) => showDialog(
      context: context,
      builder: (c) => AlertDialog(
              backgroundColor: panel,
              title: Text(title),
              content: SizedBox(
                  width: 360,
                  child: rows.isEmpty
                      ? const Text('No data yet')
                      : ListView(
                          shrinkWrap: true,
                          children: rows
                              .take(20)
                              .map((x) => ListTile(
                                  title: Text(
                                      '${x['username'] ?? x['homeClubName'] ?? x['homeClub'] ?? 'Player'}'),
                                  subtitle: Text(x['recordedAt']?.toString() ?? x['startTime']?.toString() ?? x['matchType']?.toString() ?? ''),
                                  trailing: Text(x['homeScore'] != null ? '${x['homeScore']}–${x['awayScore']}' : '${x['score'] ?? x['rating'] ?? ''}')))
                              .toList())),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c),
                    child: const Text('Done'))
              ]));
  Widget _clubs() => ListView(padding: const EdgeInsets.all(20), children: [
        _heading('CLUB DIRECTORY', 'Pick your colors.'),
        ...clubs.map((x) => Card(
            color: panel,
            child: ListTile(
                leading: CircleAvatar(
                    backgroundColor: lime.withOpacity(.12),
                    child: const Icon(Icons.shield, color: lime)),
                title: Text('${x['name'] ?? 'Club'}',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(
                    '${x['countryName'] ?? x['countryCode'] ?? 'International'}  ·  ${x['overallRating'] ?? '—'} OVR',
                    style: const TextStyle(color: muted)),
                trailing: const Icon(Icons.chevron_right, color: lime),
                onTap: () => _clubDetail(x))))
      ]);
  Future<void> _clubDetail(dynamic x) async {
    try {
      final r = await api.get('/clubs/${x['id']}');
      final c = r['club'];
      _listDialog('${c['name']}', List.of(c['players'] ?? []));
    } catch (e) {
      _toast(e.toString());
    }
  }

  Widget _community() => ListView(padding: const EdgeInsets.all(20), children: [
        _heading('THE COMMUNITY', 'Find your next rival.'),
        _action(Icons.people_alt, 'Players online', 'Live community presence',
            () async {
          try {
            final r = await api.get('/social/online?limit=30');
            _listDialog('Players online', List.of(r['users'] ?? []));
          } catch (e) {
            _toast(e.toString());
          }
        }),
        _action(Icons.chat_bubble_outline, 'Realtime chat',
            'Connected using Socket.IO', _openChat),
        const SizedBox(height: 12),
        Text(tr('Live events will appear here as players connect.'),
            style: TextStyle(color: muted))
      ]);
  Future<void> _openChat() async {
    if (user == null) {
      await _auth(guest: true);
      if (user == null || !mounted) return;
    }
    if (!mounted) return;
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) =>
                CommunityChatScreen(api: api, countryCode: countryCode)));
  }

  Widget _rankings() => ListView(padding: const EdgeInsets.all(20), children: [
        _heading('LEADERBOARD', 'Climb the table.'),
        ...rankings.asMap().entries.map((e) {
          final x = e.value;
          return Card(
              color: panel,
              child: ListTile(
                  leading: Text('#${e.key + 1}',
                      style: const TextStyle(
                          color: lime,
                          fontSize: 18,
                          fontWeight: FontWeight.w900)),
                  title:
                      Text('${x['displayName'] ?? x['username'] ?? 'Player'}'),
                  subtitle: Text('${x['countryCode'] ?? '—'}'),
                  trailing: Text('${x['rating'] ?? x['points'] ?? 0}',
                      style: const TextStyle(fontWeight: FontWeight.w900))));
        })
      ]);
  Widget _guide() => ListView(padding: const EdgeInsets.all(20), children: [
        _heading('MATCH GUIDE', 'Simple controls. Big moments.'),
        _action(
            Icons.swipe,
            'Move',
            'Use the left stick to move. Tap RUN to sprint and PRESS to challenge the AI.',
            () => _guideDialog()),
        _action(
            Icons.sports_soccer,
            'Pass',
            'Tap PASS to find a teammate. THRU leads a runner, or slide tackles off the ball.',
            () => _guideDialog()),
        _action(
            Icons.bolt,
            'Shoot',
            'Hold SHOOT to charge power, release to strike.',
            () => _guideDialog()),
        _action(
            Icons.shield,
            'Defend',
            'Hold PRESS when close to the ball carrier to try to win possession.',
            () => _guideDialog()),
        const SizedBox(height: 20),
        Text(
            vi
                ? 'Có tiếng Anh và tiếng Việt. Chọn ngôn ngữ ở phía trên.'
                : 'Available in English and Vietnamese. Use the language switch at the top.',
            style: TextStyle(color: muted))
      ]);
  void _guideDialog() => showDialog(
      context: context,
      builder: (c) => AlertDialog(
              backgroundColor: panel,
              title: Text(tr('Controls')),
              content: Text(tr(
                  'Use the left stick to move. PASS sends the ball forward; SHOT targets goal. RUN sprints, while PRESS lets you challenge the AI for possession.')),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c),
                    child: Text(tr('Got it')))
              ]));
  Widget _heading(String over, String title) => Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr(over),
            style: const TextStyle(
                color: lime,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 2)),
        const SizedBox(height: 5),
        Text(tr(title),
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900))
      ]));
}

class AdminToolsScreen extends StatefulWidget {
  final DcApi api;
  final List<dynamic> clubs;
  const AdminToolsScreen({super.key, required this.api, required this.clubs});
  @override
  State<AdminToolsScreen> createState() => _AdminToolsState();
}

class _AdminToolsState extends State<AdminToolsScreen> {
  List<dynamic> kits = [];
  List<dynamic> ads = [];
  bool busy = true;
  String? error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final values = await Future.wait(
          [widget.api.get('/kits'), widget.api.get('/stadium-ads')]);
      if (!mounted) return;
      setState(() {
        kits = List.of(values[0]['kits'] ?? []);
        ads = List.of(values[1]['configs'] ?? []);
        busy = false;
      });
    } catch (e) {
      if (mounted)
        setState(() {
          busy = false;
          error = e.toString();
        });
    }
  }

  Future<void> _editKit(dynamic kit) async {
    final color = TextEditingController(text: kit['primaryColor'] ?? '#22C55E');
    final secondary =
        TextEditingController(text: kit['secondaryColor'] ?? '#FFFFFF');
    final name = kit['clubName'] ?? kit['clubId'];
    final save = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                backgroundColor: panel,
                title: Text('${tr('Edit kit')} · $name'),
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextField(
                      controller: color,
                      decoration: InputDecoration(
                          labelText: tr('Primary color (hex)'))),
                  TextField(
                      controller: secondary,
                      decoration: InputDecoration(
                          labelText: tr('Secondary color (hex)')))
                ]),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: Text(tr('Cancel'))),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: Text(tr('Save')))
                ]));
    if (save != true) return;
    try {
      await widget.api.put('/admin/kits/${kit['clubId']}',
          {'primaryColor': color.text, 'secondaryColor': secondary.text});
      await _load();
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _editAd(dynamic config) async {
    final panels = List<Map<String, dynamic>>.from(
        (config['panels'] as List? ?? [])
            .whereType<Map>()
            .map((p) => Map<String, dynamic>.from(p)));
    if (panels.isEmpty) return;
    final brand = TextEditingController(text: panels.first['brandText'] ?? '');
    final save = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                backgroundColor: panel,
                title: Text(
                    '${_vietnamese ? 'Sửa quảng cáo' : 'Edit ad'} · ${config['stadiumName']}'),
                content: TextField(
                    controller: brand,
                    decoration: InputDecoration(labelText: tr('Brand text'))),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: Text(tr('Cancel'))),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: Text(tr('Save')))
                ]));
    if (save != true) return;
    panels.first['brandText'] = brand.text;
    try {
      await widget.api
          .put('/admin/stadium-ads/${config['stadiumId']}', {'panels': panels});
      await _load();
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: Text(tr('ADMIN TOOLS'))),
      body: busy
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(child: Text(error!))
              : ListView(padding: const EdgeInsets.all(18), children: [
                  Text(tr('CLUB KIT DESIGNER'),
                      style: TextStyle(
                          color: lime,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.4)),
                  ...kits.map((k) => Card(
                      color: panel,
                      child: ListTile(
                          title: Text(k['clubName'] ?? k['clubId']),
                          subtitle: Text(
                              '${k['primaryColor']} · ${k['pattern'] ?? 'custom'}'),
                          trailing: const Icon(Icons.edit, color: lime),
                          onTap: () => _editKit(k)))),
                  const SizedBox(height: 18),
                  Text(tr('STADIUM AD BOARDS'),
                      style: TextStyle(
                          color: lime,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.4)),
                  ...ads.map((a) => Card(
                      color: panel,
                      child: ListTile(
                          title: Text(a['stadiumName'] ?? a['stadiumId']),
                          subtitle: Text(
                              '${(a['panels'] as List? ?? const []).length} sponsor panels'),
                          trailing: const Icon(Icons.edit, color: lime),
                          onTap: () => _editAd(a))))
                ]));
}

class CommunityChatScreen extends StatefulWidget {
  final DcApi api;
  final String countryCode;
  const CommunityChatScreen(
      {super.key, required this.api, required this.countryCode});
  @override
  State<CommunityChatScreen> createState() => _CommunityChatState();
}

class _CommunityChatState extends State<CommunityChatScreen> {
  final controller = TextEditingController();
  final scroll = ScrollController();
  final messages = <Map<String, dynamic>>[];
  final gifts = <dynamic>[];
  final online = <dynamic>[];
  io.Socket? get socket => widget.api.socket;
  bool connected = false;
  String? error;
  @override
  void initState() {
    super.initState();
    final s = socket;
    if (s == null) return;
    connected = s.connected;
    s.on('connect', _onConnect);
    s.on('disconnect', _onDisconnect);
    s.on('social:sync', _onSync);
    s.on('social:chat_message', _onMessage);
    s.on('social:gift_new', _onGift);
    if (s.connected) _onConnect();
  }

  void _onConnect([dynamic _]) {
    if (!mounted) return;
    setState(() => connected = true);
    socket?.emit('social:sync', {'chatRoom': 'chat:${widget.countryCode}'});
    socket?.emit('social:chat_join', {'countryCode': widget.countryCode});
  }

  void _onDisconnect([dynamic _]) {
    if (mounted) setState(() => connected = false);
  }

  void _onSync(dynamic data) {
    if (data is! Map || !mounted) return;
    final list = data['globalMessages'];
    setState(() {
      if (list is List) {
        messages
          ..clear()
          ..addAll(
              list.whereType<Map>().map((m) => Map<String, dynamic>.from(m)));
      }
      if (data['catalog'] is List) {
        gifts
          ..clear()
          ..addAll(data['catalog']);
      }
    });
  }

  void _onMessage(dynamic data) {
    final value = data is Map ? data['message'] : null;
    if (value is! Map || !mounted) return;
    final id = value['id'];
    if (messages.any((m) => m['id'] == id)) return;
    setState(() => messages.add(Map<String, dynamic>.from(value)));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients)
        scroll.animateTo(scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 180), curve: Curves.easeOut);
    });
  }

  void _onGift(dynamic data) {
    final gift = data is Map ? data['gift'] : null;
    if (gift != null && mounted)
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              'Gift received: ${gift['item']?['name'] ?? 'Community gift'}')));
  }

  @override
  void dispose() {
    socket?.off('connect', _onConnect);
    socket?.off('disconnect', _onDisconnect);
    socket?.off('social:sync', _onSync);
    socket?.off('social:chat_message', _onMessage);
    socket?.off('social:gift_new', _onGift);
    controller.dispose();
    scroll.dispose();
    super.dispose();
  }

  void _send() {
    final text = controller.text.trim();
    if (text.isEmpty || socket == null) return;
    controller.clear();
    socket!.emitWithAck('social:chat_send', {
      'channel': 'global',
      'chatRoom': 'chat:${widget.countryCode}',
      'content': text
    }, ack: (dynamic result, [dynamic _]) {
      if (result is Map && result['ok'] != true && mounted)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('${result['error'] ?? 'Could not send message'}')));
    });
  }

  Future<void> _gift() async {
    try {
      final users = await widget.api.get('/social/online?limit=30');
      final players = List.of(users['users'] ?? []);
      if (players.isEmpty || gifts.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('No players or gifts are available right now.')));
        return;
      }
      dynamic selectedUser = players.first, selectedGift = gifts.first;
      final choice = await showDialog<bool>(
          context: context,
          builder: (c) => StatefulBuilder(
              builder: (c, set) => AlertDialog(
                      backgroundColor: panel,
                      title: const Text('Send a gift'),
                      content:
                          Column(mainAxisSize: MainAxisSize.min, children: [
                        DropdownButtonFormField<dynamic>(
                            initialValue: selectedUser,
                            items: players
                                .map((u) => DropdownMenuItem(
                                    value: u,
                                    child: Text(u['displayName'] ??
                                        u['username'] ??
                                        'Player')))
                                .toList(),
                            onChanged: (v) => set(() => selectedUser = v)),
                        DropdownButtonFormField<dynamic>(
                            initialValue: selectedGift,
                            items: gifts
                                .map((g) => DropdownMenuItem(
                                    value: g, child: Text(g['name'] ?? 'Gift')))
                                .toList(),
                            onChanged: (v) => set(() => selectedGift = v))
                      ]),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(c, false),
                            child: const Text('Cancel')),
                        FilledButton(
                            onPressed: () => Navigator.pop(c, true),
                            child: const Text('Send'))
                      ])));
      if (choice != true) return;
      socket?.emitWithAck('social:gift_send', {
        'recipientUserId': selectedUser['userId'],
        'itemId': selectedGift['id'],
        'chatRoom': 'chat:${widget.countryCode}',
        'announceInGlobal': true
      }, ack: (dynamic result, [dynamic _]) {
        if (result is Map && mounted)
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(result['ok'] == true
                  ? 'Gift sent'
                  : '${result['error'] ?? 'Gift failed'}')));
      });
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
          title: Text('${tr('THE COMMUNITY')} · ${widget.countryCode}'),
          actions: [
            IconButton(
                onPressed: _gift,
                icon: const Icon(Icons.card_giftcard, color: lime)),
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Center(
                    child: Text(
                        connected
                            ? 'LIVE'
                            : (_vietnamese
                                ? 'ĐANG KẾT NỐI LẠI'
                                : 'RECONNECTING'),
                        style: TextStyle(
                            color: connected ? lime : Colors.orangeAccent,
                            fontSize: 10,
                            fontWeight: FontWeight.w800))))
          ]),
      body: Column(children: [
        Expanded(
            child: messages.isEmpty
                ? Center(
                    child: Text(tr('Say hello to your football community.'),
                        style: TextStyle(color: muted)))
                : ListView.builder(
                    controller: scroll,
                    padding: const EdgeInsets.all(14),
                    itemCount: messages.length,
                    itemBuilder: (c, i) {
                      final m = messages[i];
                      final gift = m['giftRef'];
                      return Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              constraints: const BoxConstraints(maxWidth: 320),
                              decoration: BoxDecoration(
                                  color: panel,
                                  borderRadius: BorderRadius.circular(15)),
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${m['senderName'] ?? 'Player'}',
                                        style: const TextStyle(
                                            color: lime,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 11)),
                                    const SizedBox(height: 4),
                                    Text('${m['content'] ?? ''}'),
                                    if (gift is Map)
                                      Text('🎁 ${gift['itemName'] ?? 'Gift'}',
                                          style: const TextStyle(color: lime))
                                  ])));
                    })),
        SafeArea(
            top: false,
            child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Expanded(
                    child: TextField(
                        controller: controller,
                        onSubmitted: (_) => _send(),
                        textInputAction: TextInputAction.send,
                        decoration: InputDecoration(
                            hintText: tr('Message your community'),
                            filled: true,
                            fillColor: panel,
                            border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.all(Radius.circular(22))))),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                      onPressed: _send, icon: const Icon(Icons.send))
                ])))
      ]));
}

class RoomLobbyScreen extends StatefulWidget {
  final DcApi api;
  final List<dynamic> clubs;
  final String initialCode;
  final String userId;
  const RoomLobbyScreen(
      {super.key,
      required this.api,
      required this.clubs,
      required this.initialCode,
      required this.userId});
  @override
  State<RoomLobbyScreen> createState() => _RoomLobbyState();
}

class _RoomLobbyState extends State<RoomLobbyScreen> {
  Map<String, dynamic>? room;
  String? issue;
  bool loading = true;
  bool busy = false;
  late String clubId;
  final formation = '4-3-3';
  io.Socket? get socket => widget.api.socket;
  @override
  void initState() {
    super.initState();
    clubId = widget.clubs.isNotEmpty
        ? (widget.clubs.first['id'] ?? '').toString()
        : '';
    _enter();
  }

  Future<void> _enter() async {
    try {
      final result = widget.initialCode.isEmpty
          ? await widget.api
              .post('/rooms', {'clubId': clubId, 'formation': formation})
          : await widget.api.post(
              '/rooms/${Uri.encodeComponent(widget.initialCode.toUpperCase())}/join',
              {'clubId': clubId});
      if (!mounted) return;
      room = Map<String, dynamic>.from(result['room']);
      final s = socket;
      if (s != null) {
        s.on('room:updated', _onUpdated);
        s.on('room:match_started', _onStarted);
        s.on('room:closed', _onClosed);
        if (s.connected) {
          s.emit('room:subscribe', {'roomCode': room!['roomCode']});
        } else {
          s.on('connect', _subscribe);
        }
      }
      setState(() => loading = false);
    } catch (e) {
      if (mounted)
        setState(() {
          loading = false;
          issue = e.toString();
        });
    }
  }

  void _subscribe([dynamic _]) {
    final r = room;
    if (r != null) socket?.emit('room:subscribe', {'roomCode': r['roomCode']});
  }

  void _onUpdated(dynamic payload) {
    if (!mounted) return;
    final value = payload is Map ? payload['room'] : null;
    if (value is Map) setState(() => room = Map<String, dynamic>.from(value));
  }

  void _onStarted(dynamic payload) {
    if (!mounted || payload is! Map) return;
    final id = payload['matchId']?.toString();
    if (id == null) return;
    Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (_) => GameScreen(
                clubs: widget.clubs,
                api: widget.api,
                onlineMatchId: id,
                initialSnapshot: payload['snapshot'] is Map
                    ? Map<String, dynamic>.from(payload['snapshot'])
                    : null)));
  }

  void _onClosed(dynamic _) {
    if (mounted) setState(() => issue = 'This room was closed by its host.');
  }

  @override
  void dispose() {
    final s = socket;
    s?.off('room:updated', _onUpdated);
    s?.off('room:match_started', _onStarted);
    s?.off('room:closed', _onClosed);
    s?.off('connect', _subscribe);
    super.dispose();
  }

  Future<void> _perform(String route, Map<String, dynamic> body) async {
    final r = room;
    if (r == null) return;
    setState(() => busy = true);
    try {
      final response = await widget.api
          .post('/rooms/${Uri.encodeComponent(r['roomCode'])}/$route', body);
      if (mounted)
        setState(() => room = Map<String, dynamic>.from(response['room']));
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _selectClub(String? value) async {
    if (value == null) return;
    setState(() => clubId = value);
    await _perform('club', {'clubId': value, 'formation': formation});
  }

  @override
  Widget build(BuildContext context) {
    final current = room;
    final members =
        (current?['members'] as List? ?? const []).whereType<Map>().toList();
    final isHost = current != null && current['hostUserId'] == widget.userId;
    final myMembership =
        members.where((member) => member['userId'] == widget.userId).toList();
    final isReady =
        myMembership.isNotEmpty && myMembership.first['isReady'] == true;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Private room'))),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : issue != null && current == null
              ? Center(child: Text(issue!))
              : ListView(padding: const EdgeInsets.all(20), children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                        color: panel, borderRadius: BorderRadius.circular(22)),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tr('ROOM CODE'),
                              style: TextStyle(
                                  color: muted,
                                  fontSize: 11,
                                  letterSpacing: 2)),
                          const SizedBox(height: 5),
                          Row(children: [
                            Text('${current?['roomCode'] ?? '—'}',
                                style: const TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.w900,
                                    color: lime,
                                    letterSpacing: 4)),
                            const Spacer(),
                            IconButton(
                                onPressed: _subscribe,
                                icon: const Icon(Icons.sync)),
                          ]),
                          Text(
                              tr(isHost
                                  ? 'You are the host'
                                  : 'Waiting for host to start'),
                              style: const TextStyle(color: muted)),
                        ]),
                  ),
                  const SizedBox(height: 18),
                  Text(tr('YOUR CLUB'),
                      style: TextStyle(
                          color: muted, fontSize: 11, letterSpacing: 1.5)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: clubId.isEmpty ? null : clubId,
                    decoration: const InputDecoration(
                        filled: true,
                        fillColor: panel,
                        border: OutlineInputBorder()),
                    items: widget.clubs
                        .map((club) => DropdownMenuItem<String>(
                            value: club['id'].toString(),
                            child: Text(club['name']?.toString() ?? 'Club')))
                        .toList(),
                    onChanged: busy ? null : _selectClub,
                  ),
                  const SizedBox(height: 18),
                  Text(tr('PLAYERS'),
                      style: TextStyle(
                          color: muted, fontSize: 11, letterSpacing: 1.5)),
                  ...members.map((member) => Card(
                        color: panel,
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: member['isReady'] == true
                                ? lime
                                : Colors.white12,
                            child: Icon(
                                member['side'] == 'home'
                                    ? Icons.shield
                                    : Icons.sports_soccer,
                                color: member['isReady'] == true
                                    ? ink
                                    : Colors.white),
                          ),
                          title: Text(
                              '${member['displayName'] ?? member['username'] ?? 'Player'}'),
                          subtitle: Text(
                              '${member['side']} · ${member['connectionStatus'] ?? 'connected'}',
                              style: const TextStyle(color: muted)),
                          trailing: Text(
                              tr(member['isReady'] == true
                                  ? 'READY'
                                  : 'NOT READY'),
                              style: TextStyle(
                                  color:
                                      member['isReady'] == true ? lime : muted,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800)),
                        ),
                      )),
                  if (members.length < 2)
                    Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                            tr('Share the room code with a friend. The lobby updates when they join.'),
                            style: const TextStyle(color: muted))),
                  const SizedBox(height: 8),
                  FilledButton(
                      onPressed: busy || current == null
                          ? null
                          : () => _perform('ready', {'isReady': !isReady}),
                      child: Text(tr(isReady ? 'CANCEL READY' : 'READY UP'))),
                  if (isHost)
                    Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: FilledButton.icon(
                            onPressed: busy || members.length < 2
                                ? null
                                : () => _perform('start', {}),
                            icon: const Icon(Icons.play_arrow),
                            label: Text(tr('START MATCH')))),
                  if (issue != null)
                    Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Text(issue!,
                            style:
                                const TextStyle(color: Colors.orangeAccent))),
                ]),
    );
  }
}

class GameScreen extends StatefulWidget {
  final List<dynamic> clubs;
  final DcApi api;
  final String? onlineMatchId;
  final Map<String, dynamic>? initialSnapshot;
  final String? homeClubId;
  final String? awayClubId;
  final String homeFormation;
  final String awayFormation;
  final String aiDifficulty;
  final int durationMinutes;
  final Map<String, List<String>> skillByPosition;
  final double playerOverall;
  final double awayOverall;
  final List<Map<String, dynamic>> homeRoster;
  final List<Map<String, dynamic>> awayRoster;
  final String? soloMatchId;
  const GameScreen(
      {super.key,
      required this.clubs,
      required this.api,
      this.onlineMatchId,
      this.initialSnapshot,
      this.homeClubId,
      this.awayClubId,
      this.homeFormation = '4-3-3',
      this.awayFormation = '4-4-2',
      this.aiDifficulty = 'amateur',
      this.durationMinutes = 2,
      this.skillByPosition = const {},
      this.playerOverall = 75,
      this.awayOverall = 75,
      this.homeRoster = const [],
      this.awayRoster = const [],
      this.soloMatchId});
  @override
  State<GameScreen> createState() => _GameState();
}

class _GameState extends State<GameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker;
  Duration last = Duration.zero;
  Offset ball = const Offset(.5, .5), player = const Offset(.32, .58);
  Offset move = Offset.zero;
  int home = 0, away = 0, seconds = 120;
  late final SoloMatchEngine solo = SoloMatchEngine(
      homeFormation: widget.homeFormation,
      awayFormation: widget.awayFormation,
      skillByPosition: widget.skillByPosition,
      playerOverall: widget.playerOverall,
      awayOverall: widget.awayOverall,
      homeRoster: widget.homeRoster,
      awayRoster: widget.awayRoster,
      aiDifficulty: widget.aiDifficulty,
      durationSeconds: widget.durationMinutes * 60.0);
  bool resultShown = false;
  bool sprinting = false;
  bool pressing = false;
  bool hapticsEnabled = true;
  bool soundEnabled = true;
  bool lowGraphics = false;
  double cameraZoom = 1.0;
  bool running = true;
  Timer? timer;
  Timer? _chargeTimer;
  final Stopwatch _actionCharge = Stopwatch();
  double shotCharge = 0;
  String? matchId;
  Map<String, dynamic>? onlineState;
  List<Offset> onlinePlayers = [];
  Timer? inputTimer;
  int inputSeq = 0;
  bool sceneReady = false;
  bool _resumeAfterLifecycle = false;
  late final ValueNotifier<FootballSceneData> sceneData = ValueNotifier(
      FootballSceneData(
          ball: ball,
          ballHeight: solo.ballHeight,
          homePlayers: solo.homePlayers,
          awayPlayers: solo.awayPlayers,
          homeKeeperIndex: solo.homeKeeperSceneIndex,
          awayKeeperIndex: solo.awayKeeperSceneIndex,
          homeKeeperDive: solo.homeKeeperDiveProgress,
          awayKeeperDive: solo.awayKeeperDiveProgress));
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    seconds = widget.durationMinutes * 60;
    _loadMatchPreferences();
    _ticker = createTicker((elapsed) {
      final dt = (elapsed - last).inMicroseconds / 1e6;
      last = elapsed;
      if (!running) return;
      if (widget.onlineMatchId == null) {
        final previousHome = solo.homeScore;
        final previousAway = solo.awayScore;
        solo.update(dt, move, sprint: sprinting, pressure: pressing);
        if (previousHome != solo.homeScore || previousAway != solo.awayScore) {
          if (hapticsEnabled) HapticFeedback.heavyImpact();
          if (soundEnabled) SystemSound.play(SystemSoundType.click);
        }
        setState(() {
          player = solo.player;
          ball = solo.ball;
          home = solo.homeScore;
          away = solo.awayScore;
        });
        _publishScene();
        if (solo.isFinished) _showSoloResult();
      } else {
        setState(() {
          player = Offset(
            (player.dx + move.dx * dt * .22).clamp(.05, .95).toDouble(),
            (player.dy + move.dy * dt * .22).clamp(.08, .92).toDouble(),
          );
        });
        _publishScene();
      }
    });
    _ticker.start();
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!running) return;
      if (widget.onlineMatchId == null) {
        final remaining = (widget.durationMinutes * 60 - solo.elapsedSeconds)
            .ceil()
            .clamp(0, widget.durationMinutes * 60);
        if (seconds != remaining) setState(() => seconds = remaining);
        if (solo.isFinished) _showSoloResult();
        return;
      }
      if (seconds > 0) {
        setState(() => seconds--);
      } else {
        setState(() => running = false);
      }
    });
    if (widget.onlineMatchId != null) {
      onlineState = widget.initialSnapshot;
      _attachOnline();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _resumeAfterLifecycle = running;
      if (_resumeAfterLifecycle) {
        setState(() {
          running = false;
          move = Offset.zero;
          sprinting = false;
          pressing = false;
        });
      }
      if (_ticker.isActive) _ticker.stop();
      inputTimer?.cancel();
      return;
    }

    if (state == AppLifecycleState.resumed && mounted) {
      final shouldResume = _resumeAfterLifecycle;
      _resumeAfterLifecycle = false;
      last = Duration.zero;
      if (shouldResume) setState(() => running = true);
      _ticker.start();
      if (widget.onlineMatchId != null) {
        final socket = widget.api.socket;
        final id = widget.onlineMatchId;
        if (socket != null && id != null) {
          if (socket.connected) socket.emit('match:join', {'matchId': id});
          if (running) {
            inputTimer = Timer.periodic(
                const Duration(milliseconds: 40), (_) => _sendInput());
          }
        }
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    inputTimer?.cancel();
    final socket = widget.api.socket;
    socket?.off('match:state', _onOnlineState);
    socket?.off('match:reconnected_state', _onReconnectState);
    socket?.off('match:bin', _onBinary);
    socket?.off('match:finished', _onFinished);
    _ticker.dispose();
    sceneData.dispose();
    super.dispose();
  }

  int _clubColor(String? id, int fallback) {
    if (id == null) return fallback;
    for (final club in widget.clubs) {
      if (club['id']?.toString() == id) {
        final raw =
            (club['customKit']?['primaryColor'] ?? club['primaryColor'] ?? '')
                .toString()
                .replaceAll('#', '');
        final parsed = int.tryParse(raw, radix: 16);
        if (parsed != null) return 0xff000000 | parsed;
      }
    }
    return fallback;
  }

  void _publishScene() {
    sceneData.value = FootballSceneData(
      ball: ball,
      ballHeight: widget.onlineMatchId == null ? solo.ballHeight : .22,
      homePlayers: widget.onlineMatchId == null
          ? solo.homePlayers
          : onlinePlayers.take(11).toList(),
      awayPlayers: widget.onlineMatchId == null
          ? solo.awayPlayers
          : onlinePlayers.skip(11).toList(),
      homeKeeperIndex:
          widget.onlineMatchId == null ? solo.homeKeeperSceneIndex : 0,
      awayKeeperIndex:
          widget.onlineMatchId == null ? solo.awayKeeperSceneIndex : 0,
      homeKeeperDive:
          widget.onlineMatchId == null ? solo.homeKeeperDiveProgress : 0,
      awayKeeperDive:
          widget.onlineMatchId == null ? solo.awayKeeperDiveProgress : 0,
      cameraZoom: cameraZoom,
      homeColor: _clubColor(widget.homeClubId, 0xff19b981),
      awayColor: _clubColor(widget.awayClubId, 0xffe34255),
    );
  }

  Future<void> _loadMatchPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      soundEnabled = prefs.getBool('dc_sound') ?? true;
      hapticsEnabled = prefs.getBool('dc_haptics') ?? true;
      lowGraphics = prefs.getBool('dc_low_graphics') ?? false;
      cameraZoom = prefs.getDouble('dc_camera_zoom') ?? 1.0;
    });
    _publishScene();
  }

  Future<void> _saveMatchPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dc_sound', soundEnabled);
    await prefs.setBool('dc_haptics', hapticsEnabled);
    await prefs.setBool('dc_low_graphics', lowGraphics);
    await prefs.setDouble('dc_camera_zoom', cameraZoom);
  }

  void _showMatchSettings() {
    showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
            builder: (dialogContext, refresh) => AlertDialog(
                  backgroundColor: panel,
                  title: Text(tr('MATCH SETTINGS')),
                  content: Column(mainAxisSize: MainAxisSize.min, children: [
                    DropdownButtonFormField<double>(
                        initialValue: cameraZoom,
                        decoration: const InputDecoration(labelText: 'Camera'),
                        items: const [
                          DropdownMenuItem(
                              value: 1.0, child: Text('Broadcast')),
                          DropdownMenuItem(
                              value: 1.15, child: Text('Action zoom'))
                        ],
                        onChanged: (v) {
                          if (v == null) return;
                          setState(() => cameraZoom = v);
                          _publishScene();
                          refresh(() {});
                          _saveMatchPreferences();
                        }),
                    SwitchListTile(
                        title: Text(tr('Sound cues')),
                        value: soundEnabled,
                        onChanged: (v) {
                          setState(() => soundEnabled = v);
                          refresh(() {});
                          _saveMatchPreferences();
                        }),
                    SwitchListTile(
                        title: Text(tr('Haptic feedback')),
                        value: hapticsEnabled,
                        onChanged: (v) {
                          setState(() => hapticsEnabled = v);
                          refresh(() {});
                          _saveMatchPreferences();
                        }),
                    SwitchListTile(
                        title: Text(tr('Low power graphics')),
                        subtitle: Text(
                            tr('Reduce field details for older phones'),
                            style: TextStyle(fontSize: 11, color: muted)),
                        value: lowGraphics,
                        onChanged: (v) {
                          setState(() => lowGraphics = v);
                          refresh(() {});
                          _saveMatchPreferences();
                        }),
                  ]),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        child: Text(tr('DONE')))
                  ],
                )));
  }

  void _attachOnline() {
    final s = widget.api.socket;
    final id = widget.onlineMatchId;
    if (s == null || id == null) return;
    s.on('match:state', _onOnlineState);
    s.on('match:reconnected_state', _onReconnectState);
    s.on('match:bin', _onBinary);
    s.on('match:finished', _onFinished);
    s.on('connect', (_) => s.emit('match:join', {'matchId': id}));
    if (s.connected) s.emit('match:join', {'matchId': id});
    inputTimer =
        Timer.periodic(const Duration(milliseconds: 40), (_) => _sendInput());
  }

  void _onOnlineState(dynamic value) {
    if (value is Map && mounted)
      setState(() {
        onlineState = Map<String, dynamic>.from(value);
        home = (value['homeScore'] as num?)?.toInt() ?? home;
        away = (value['awayScore'] as num?)?.toInt() ?? away;
        seconds = (((value['realDurationSec'] as num?)?.toDouble() ?? 150) -
                ((value['realElapsedSec'] as num?)?.toDouble() ?? 0))
            .ceil()
            .clamp(0, 9999);
        final b = value['ball'];
        if (b is Map) {
          ball = Offset(((b['x'] as num).toDouble() / 104 + .5).clamp(0.0, 1.0),
              ((b['z'] as num).toDouble() / 68 + .5).clamp(0.0, 1.0));
        }
      });
    _publishScene();
  }

  void _onReconnectState(dynamic value) {
    if (value is Map) _onOnlineState(value['snapshot']);
  }

  void _onBinary(dynamic value) {
    Uint8List? bytes;
    if (value is Uint8List)
      bytes = value;
    else if (value is List<int>)
      bytes = Uint8List.fromList(value);
    else if (value is ByteBuffer) bytes = value.asUint8List();
    if (bytes == null || bytes.length < 42 || bytes[0] != 0xdc || bytes[1] != 1)
      return;
    final d = ByteData.sublistView(bytes);
    final elapsed = d.getUint16(12, Endian.little) / 10;
    final pitchX = d.getInt16(24, Endian.little) / 100;
    final pitchZ = d.getInt16(28, Endian.little) / 100;
    if (!mounted) return;
    setState(() {
      home = bytes![10];
      away = bytes[11];
      seconds =
          (((onlineState?['realDurationSec'] as num?)?.toDouble() ?? 150) -
                  elapsed)
              .ceil()
              .clamp(0, 9999);
      ball = Offset((pitchX / 104 + .5).clamp(0.0, 1.0),
          (pitchZ / 68 + .5).clamp(0.0, 1.0));
      final count = bytes[22];
      final values = <Offset>[];
      for (var i = 0; i < count && 42 + i * 8 + 3 < bytes.length; i++) {
        final offset = 42 + i * 8;
        final x = d.getInt16(offset, Endian.little) / 100;
        final z = d.getInt16(offset + 2, Endian.little) / 100;
        values.add(Offset(
            (x / 104 + .5).clamp(0.0, 1.0), (z / 68 + .5).clamp(0.0, 1.0)));
      }
      onlinePlayers = values;
    });
    _publishScene();
  }

  void _onFinished(dynamic value) {
    if (!mounted) return;
    setState(() => running = false);
    showDialog(
        context: context,
        builder: (c) => AlertDialog(
                backgroundColor: panel,
                title: Text(tr('FULL TIME')),
                content: Text('${tr('Final score')}  $home — $away'),
                actions: [
                  TextButton(
                      onPressed: () {
                        Navigator.pop(c);
                        Navigator.pop(context);
                      },
                      child: Text(tr('BACK TO MENU')))
                ]));
  }

  void _sendInput(
      {bool pass = false,
      bool through = false,
      bool shoot = false,
      double passPower = .52,
      double shootPower = .8}) {
    final id = widget.onlineMatchId;
    final s = widget.api.socket;
    if (id == null || s == null || !running) return;
    s.emit('match:input', {
      'matchId': id,
      'input': {
        'moveX': move.dx,
        'moveZ': move.dy,
        'sprint': sprinting,
        'passPressed': pass && !through,
        'passPower': pass && !through ? passPower : 0,
        'throughPressed': through,
        'shootPressed': shoot,
        'shootPower': shoot ? shootPower : 0,
        'switchPressed': false,
        'pressTeammate': pressing,
        'mentality': 'balanced',
        'seq': inputSeq++
      }
    });
  }

  void passBall({double power = .52, bool through = false}) {
    if (widget.onlineMatchId != null) {
      _sendInput(pass: true, through: through, passPower: power);
      return;
    }
    solo.pass(power: power, through: through);
    if (soundEnabled) SystemSound.play(SystemSoundType.click);
    setState(() => ball = solo.ball);
  }

  Future<void> _showSoloResult() async {
    if (resultShown || !mounted) return;
    resultShown = true;
    setState(() => running = false);
    final prefs = await SharedPreferences.getInstance();
    final previous = prefs.getString('dc_local_matches');
    final matches =
        previous == null ? <dynamic>[] : (jsonDecode(previous) as List);
    matches.add({
      'matchType': widget.soloMatchId == null ? 'solo-local' : 'solo',
      if (widget.soloMatchId != null) 'matchId': widget.soloMatchId,
      'homeClub': _clubName(widget.homeClubId, 'HOME'),
      'awayClub': _clubName(widget.awayClubId, 'AI ${widget.aiDifficulty}'),
      'homeScore': home,
      'awayScore': away,
      'durationMinutes': widget.durationMinutes,
      'homeFormation': widget.homeFormation,
      'awayFormation': widget.awayFormation,
      'aiDifficulty': widget.aiDifficulty,
      'shots': solo.shots,
      'aiShots': solo.aiShots,
      'passes': solo.passes,
      'passesCompleted': solo.homePassesCompleted,
      'aiPasses': solo.aiPasses,
      'aiPassesCompleted': solo.awayPassesCompleted,
      'tackles': solo.tackles,
      'aiTackles': solo.aiTackles,
      'saves': solo.saves,
      'homeCorners': solo.homeCorners,
      'awayCorners': solo.awayCorners,
      'homeFouls': solo.homeFouls,
      'awayFouls': solo.awayFouls,
      'events': solo.events,
      'recordedAt': DateTime.now().toIso8601String()
    });
    await prefs.setString(
        'dc_local_matches',
        jsonEncode(matches.length > 50
            ? matches.sublist(matches.length - 50)
            : matches));
    var serverSaved = false;
    if (widget.soloMatchId != null) {
      try {
        final zeroStats = <String, dynamic>{
          'possessionTicks': 0,
          'possessionPct': 50,
          'shots': 0,
          'shotsOnTarget': 0,
          'passesAttempted': 0,
          'passesCompleted': 0,
          'tackles': 0,
          'fouls': 0,
          'saves': 0,
          'corners': 0,
        };
        final homeStats = Map<String, dynamic>.from(zeroStats)
          ..['shots'] = solo.shots
          ..['passesAttempted'] = solo.passes
          ..['passesCompleted'] = solo.homePassesCompleted
          ..['tackles'] = solo.tackles
          ..['saves'] = solo.saves
          ..['corners'] = solo.homeCorners
          ..['fouls'] = solo.homeFouls;
        final awayStats = Map<String, dynamic>.from(zeroStats)
          ..['shots'] = solo.aiShots
          ..['passesAttempted'] = solo.aiPasses
          ..['passesCompleted'] = solo.awayPassesCompleted
          ..['tackles'] = solo.aiTackles
          ..['corners'] = solo.awayCorners
          ..['fouls'] = solo.awayFouls;
        final events = solo.events
            .map((event) => <String, dynamic>{
                  'id': event['id']?.toString() ?? 'event',
                  'type': event['type']?.toString() ?? 'goal',
                  'minute': (event['minute'] as num?)?.toInt() ?? 0,
                  'side': event['side']?.toString() ?? 'home',
                  'playerName': event['playerName']?.toString() ?? 'Player',
                  'description': event['description']?.toString() ?? '',
                  'timestamp': (event['timestamp'] as num?)?.toInt() ??
                      DateTime.now().millisecondsSinceEpoch,
                })
            .toList();
        await widget.api.completeSoloMatch(widget.soloMatchId!, {
          'homeScore': home,
          'awayScore': away,
          'statistics': {'home': homeStats, 'away': awayStats},
          'events': events,
        });
        serverSaved = true;
      } catch (_) {
        // Keep the completed match available in local history if sync fails.
      }
    }
    if (!mounted) return;
    showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
              backgroundColor: panel,
              title: Text(tr('FULL TIME'),
                  style: TextStyle(color: lime, letterSpacing: 2)),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('$home  —  $away',
                    style: const TextStyle(
                        fontSize: 36, fontWeight: FontWeight.w900)),
                const SizedBox(height: 12),
                Text(
                    '${tr('Shots')} ${solo.shots}   ·   ${tr('Passes')} ${solo.passes}   ·   ${tr('Tackles')} ${solo.tackles}   ·   ${tr('Saves')} ${solo.saves}',
                    style: const TextStyle(color: muted)),
                const SizedBox(height: 8),
                Text(
                    tr(serverSaved
                        ? 'Saved to your account'
                        : 'Saved on this device'),
                    style: TextStyle(color: muted, fontSize: 12)),
              ]),
              actions: [
                TextButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      Navigator.pop(context);
                    },
                    child: Text(tr('MENU'))),
                FilledButton(
                    onPressed: () => _rematch(dialogContext),
                    child: Text(tr('REMATCH'))),
              ],
            ));
  }

  Future<void> _rematch(BuildContext dialogContext) async {
    Navigator.pop(dialogContext);
    String? nextMatchId;
    try {
      final created = await widget.api.createSoloMatch({
        'homeClubId': widget.homeClubId,
        'awayClubId': widget.awayClubId,
        'homeFormation': widget.homeFormation,
        'awayFormation': widget.awayFormation,
        'aiDifficulty': widget.aiDifficulty,
        'durationMinutes': widget.durationMinutes,
      });
      nextMatchId = created['matchId']?.toString();
    } catch (_) {}
    if (!mounted) return;
    Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (_) => GameScreen(
                  clubs: widget.clubs,
                  api: widget.api,
                  homeClubId: widget.homeClubId,
                  awayClubId: widget.awayClubId,
                  homeFormation: widget.homeFormation,
                  awayFormation: widget.awayFormation,
                  aiDifficulty: widget.aiDifficulty,
                  durationMinutes: widget.durationMinutes,
                  skillByPosition: widget.skillByPosition,
                  playerOverall: widget.playerOverall,
                  awayOverall: widget.awayOverall,
                  homeRoster: widget.homeRoster,
                  awayRoster: widget.awayRoster,
                  soloMatchId: nextMatchId,
                )));
  }

  void toggleSprint() {
    setState(() => sprinting = !sprinting);
    if (widget.onlineMatchId != null) _sendInput();
  }

  void togglePressure() {
    setState(() => pressing = !pressing);
    if (widget.onlineMatchId != null) _sendInput();
  }

  void _toggleRunning() {
    setState(() => running = !running);
    if (!running) {
      move = Offset.zero;
      sprinting = false;
      pressing = false;
      return;
    }
    last = Duration.zero;
    if (!_ticker.isActive) _ticker.start();
    if (widget.onlineMatchId != null && inputTimer?.isActive != true) {
      inputTimer =
          Timer.periodic(const Duration(milliseconds: 40), (_) => _sendInput());
    }
  }

  void shoot({double power = .8}) {
    if (widget.onlineMatchId != null) {
      _sendInput(shoot: true, shootPower: power);
      return;
    }
    solo.shoot(power: power);
    if (soundEnabled) SystemSound.play(SystemSoundType.click);
    setState(() => ball = solo.ball);
  }

  void _beginCharge(bool isShot, TapDownDetails _) {
    if (!running || widget.onlineMatchId == null && solo.phase != 'PLAYING') {
      return;
    }
    _actionCharge
      ..reset()
      ..start();
    _chargeTimer?.cancel();
    _chargeTimer = Timer.periodic(const Duration(milliseconds: 32), (_) {
      if (!mounted) return;
      final limit = isShot ? 680.0 : 550.0;
      setState(() => shotCharge =
          (_actionCharge.elapsedMilliseconds / limit).clamp(0.0, 1.0));
    });
  }

  void _releaseCharge(bool isShot, TapUpDetails _, {bool isThrough = false}) {
    if (!_actionCharge.isRunning) return;
    _actionCharge.stop();
    _chargeTimer?.cancel();
    final minimum = isShot ? .28 : .25;
    final limit = isShot ? 680.0 : 550.0;
    final power = (_actionCharge.elapsedMilliseconds / limit)
        .clamp(minimum, 1.0)
        .toDouble();
    setState(() => shotCharge = 0);
    if (isShot) {
      shoot(power: power);
    } else {
      passBall(power: power, through: isThrough);
    }
  }

  @override
  Widget build(BuildContext context) {
    final phaseBanner = solo.phaseLabel;
    final compactControls = MediaQuery.sizeOf(context).width < 520;
    return Scaffold(
      backgroundColor: ink,
      appBar: AppBar(
        backgroundColor: ink,
        title: Text(
            tr(widget.onlineMatchId == null ? 'QUICK MATCH' : 'ONLINE MATCH'),
            style: TextStyle(fontSize: 13, letterSpacing: 2)),
        actions: [
          IconButton(
              onPressed: _showMatchSettings,
              icon: const Icon(Icons.settings_outlined)),
          TextButton(
              onPressed: _toggleRunning,
              child: Text(tr(running ? 'PAUSE' : 'RESUME'),
                  style: const TextStyle(color: lime)))
        ],
      ),
      body: Column(children: [
        Padding(
            padding: const EdgeInsets.all(12),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Flexible(
                  child: Text(_clubName(widget.homeClubId, 'HOME'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 10,
                          color: muted,
                          fontWeight: FontWeight.w800))),
              const SizedBox(width: 8),
              Text('$home',
                  style: const TextStyle(
                      fontSize: 28, fontWeight: FontWeight.w900, color: lime)),
              const Text('  —  ', style: TextStyle(color: muted)),
              Text('$away',
                  style: const TextStyle(
                      fontSize: 28, fontWeight: FontWeight.w900)),
              const SizedBox(width: 8),
              Flexible(
                  child: Text(_clubName(widget.awayClubId, 'AI'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 10,
                          color: muted,
                          fontWeight: FontWeight.w800))),
              const SizedBox(width: 12),
              Text(
                  '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ])),
        Expanded(
            child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: GestureDetector(
                    onPanUpdate: (d) {
                      final size = MediaQuery.sizeOf(context);
                      setState(() => move = Offset(
                          (d.delta.dx / size.width * 5).clamp(-1, 1).toDouble(),
                          (d.delta.dy / size.height * 5)
                              .clamp(-1, 1)
                              .toDouble()));
                    },
                    onPanEnd: (_) => setState(() => move = Offset.zero),
                    child: Stack(fit: StackFit.expand, children: [
                      if (!sceneReady)
                        CustomPaint(
                          painter: PitchPainter(
                            ball: ball,
                            player: player,
                            zoom: cameraZoom,
                            lowGraphics: lowGraphics,
                            homePlayers: widget.onlineMatchId == null
                                ? solo.homePlayers
                                : onlinePlayers.take(11).toList(),
                            awayPlayers: widget.onlineMatchId == null
                                ? solo.awayPlayers
                                : onlinePlayers.skip(11).toList(),
                          ),
                        ),
                      Football3DView(
                        data: sceneData,
                        lowGraphics: lowGraphics,
                        onReady: () {
                          if (mounted) setState(() => sceneReady = true);
                        },
                      ),
                      if (widget.onlineMatchId == null && phaseBanner != null)
                        IgnorePointer(
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 22, vertical: 14),
                              decoration: BoxDecoration(
                                  color: ink.withOpacity(.88),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: lime)),
                              child: Text(tr(phaseBanner),
                                  style: const TextStyle(
                                      color: lime,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 2)),
                            ),
                          ),
                        ),
                    ]),
                  ),
                ))),
        Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 26),
            child: Row(children: [
              SizedBox(
                  width: compactControls ? 68 : 94,
                  height: compactControls ? 68 : 94,
                  child: Center(
                      child: Transform.scale(
                          scale: compactControls ? .72 : 1,
                          child: _Joystick(
                              onMove: (v) => setState(() => move = v))))),
              const Spacer(),
              _chargedButton(tr('PASS'),
                  isShot: false, compact: compactControls),
              _chargedButton(tr('THRU'),
                  isShot: false, isThrough: true, compact: compactControls),
              _chargedButton(tr('SHOT'),
                  isShot: true, compact: compactControls),
              _button(sprinting ? '${tr('RUN')} ✓' : tr('RUN'), toggleSprint,
                  active: sprinting, size: compactControls ? 44 : 58),
              _button(
                  pressing ? '${tr('PRESS')} ✓' : tr('PRESS'), togglePressure,
                  active: pressing, size: compactControls ? 44 : 58),
            ])),
      ]),
    );
  }

  String _clubName(String? id, String fallback) {
    if (id == null) return fallback;
    for (final club in widget.clubs) {
      if (club['id']?.toString() == id)
        return club['name']?.toString() ?? fallback;
    }
    return fallback;
  }

  Widget _button(String s, VoidCallback f,
          {bool active = false, double size = 58}) =>
      SizedBox(
          width: size,
          height: size,
          child: FilledButton(
              onPressed: f,
              style: FilledButton.styleFrom(
                  backgroundColor: s == 'SHOT' || active ? lime : panel,
                  foregroundColor: s == 'SHOT' || active ? ink : Colors.white,
                  shape: const CircleBorder()),
              child: Text(s,
                  style: const TextStyle(
                      fontSize: 9, fontWeight: FontWeight.w900))));

  Widget _chargedButton(String label,
          {required bool isShot,
          bool isThrough = false,
          bool compact = false}) =>
      GestureDetector(
        onTapDown: (details) => _beginCharge(isShot, details),
        onTapUp: (details) =>
            _releaseCharge(isShot, details, isThrough: isThrough),
        onTapCancel: () {
          _actionCharge.stop();
          _chargeTimer?.cancel();
          if (mounted) setState(() => shotCharge = 0);
        },
        child: SizedBox(
          width: compact ? 44 : 62,
          height: compact ? 44 : 62,
          child: Stack(alignment: Alignment.center, children: [
            SizedBox(
              width: compact ? 44 : 62,
              height: compact ? 44 : 62,
              child: CircularProgressIndicator(
                value: shotCharge,
                strokeWidth: 3,
                backgroundColor: Colors.white12,
                color: isShot ? Colors.amberAccent : lime,
              ),
            ),
            Container(
              width: compact ? 38 : 52,
              height: compact ? 38 : 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isShot
                    ? lime
                    : (isThrough ? const Color(0xff344d80) : panel),
                shape: BoxShape.circle,
              ),
              child: Text(label,
                  style: TextStyle(
                      color: isShot ? ink : Colors.white,
                      fontSize: compact ? 7 : 9,
                      fontWeight: FontWeight.w900)),
            ),
          ]),
        ),
      );
}

class _Joystick extends StatefulWidget {
  final ValueChanged<Offset> onMove;
  const _Joystick({required this.onMove});
  @override
  State<_Joystick> createState() => _JoyState();
}

class _JoyState extends State<_Joystick> {
  Offset p = Offset.zero;
  @override
  Widget build(BuildContext context) => GestureDetector(
      onPanUpdate: (d) {
        final q = (context.findRenderObject() as RenderBox)
            .globalToLocal(d.globalPosition);
        final c = Offset(47, 47);
        final v = q - c;
        final n = v.distance > 35 ? v * (35 / v.distance) : v;
        setState(() => p = n);
        widget.onMove(Offset(n.dx / 35, n.dy / 35));
      },
      onPanEnd: (_) {
        setState(() => p = Offset.zero);
        widget.onMove(Offset.zero);
      },
      child: SizedBox(
          width: 94, height: 94, child: CustomPaint(painter: JoyPainter(p))));
}

class JoyPainter extends CustomPainter {
  final Offset p;
  JoyPainter(this.p);
  @override
  void paint(Canvas c, Size s) {
    c.drawCircle(s.center(Offset.zero), 46,
        Paint()..color = Colors.white.withOpacity(.08));
    c.drawCircle(s.center(Offset.zero), 24,
        Paint()..color = Colors.white.withOpacity(.07));
    c.drawCircle(s.center(Offset.zero) + p, 18, Paint()..color = lime);
  }

  @override
  bool shouldRepaint(covariant JoyPainter old) => p != old.p;
}

class PitchPainter extends CustomPainter {
  final Offset ball, player;
  final List<Offset> homePlayers;
  final List<Offset> awayPlayers;
  final double zoom;
  final bool lowGraphics;
  PitchPainter(
      {required this.ball,
      required this.player,
      this.homePlayers = const [],
      this.awayPlayers = const [],
      this.zoom = 1.0,
      this.lowGraphics = false});
  @override
  void paint(Canvas c, Size s) {
    c.save();
    c.translate(s.width / 2, s.height / 2);
    c.scale(zoom);
    c.translate(-s.width / 2, -s.height / 2);
    final r = Offset.zero & s;
    final p = Paint()..color = const Color(0xff12613d);
    c.drawRect(r, p);
    if (!lowGraphics)
      for (var i = 0; i < 8; i++) {
        c.drawRect(
            Rect.fromLTWH(s.width * i / 8, 0, s.width / 8, s.height),
            Paint()
              ..color = i.isEven
                  ? Colors.white.withOpacity(.025)
                  : Colors.transparent);
      }
    final line = Paint()
      ..color = Colors.white.withOpacity(.68)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    c.drawRect(Rect.fromLTWH(12, 12, s.width - 24, s.height - 24), line);
    c.drawLine(
        Offset(s.width / 2, 12), Offset(s.width / 2, s.height - 12), line);
    c.drawCircle(Offset(s.width / 2, s.height / 2), s.width * .14, line);
    c.drawRect(
        Rect.fromLTWH(12, s.height * .28, s.width * .16, s.height * .44), line);
    c.drawRect(
        Rect.fromLTWH(s.width - 12 - s.width * .16, s.height * .28,
            s.width * .16, s.height * .44),
        line);
    _dot(c, s, ball, Colors.white, 8);
    for (final teammate in homePlayers.skip(1)) {
      _dot(c, s, teammate, const Color(0xffd8ff8c), 7);
    }
    for (final rival in awayPlayers) {
      _dot(c, s, rival, const Color(0xffff6b6b), 7);
    }
    _dot(c, s, player, lime, 12);
    c.restore();
  }

  void _dot(Canvas c, Size s, Offset o, Color color, double radius) {
    c.drawCircle(Offset(o.dx * s.width, o.dy * s.height), radius,
        Paint()..color = Colors.black.withOpacity(.2));
    c.drawCircle(Offset(o.dx * s.width, o.dy * s.height), radius,
        Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant PitchPainter o) =>
      ball != o.ball ||
      player != o.player ||
      zoom != o.zoom ||
      lowGraphics != o.lowGraphics ||
      !identical(homePlayers, o.homePlayers) ||
      !identical(awayPlayers, o.awayPlayers);
}
