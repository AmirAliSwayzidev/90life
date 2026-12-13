import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

const bg = Color(0xFF0D1115);
const panel = Color(0xFF171E21);
const panel2 = Color(0xFF20292C);
const line = Color(0xFF2A3738);
const emerald = Color(0xFF39C69A);
const gold = Color(0xFFE2BD69);
const purple = Color(0xFFA88AF2);
const muted = Color(0xFF9BA9A6);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppStore.instance.init();
  await NoticeService.instance.init();
  runApp(const NinetyApp());
}

class Habit {
  Habit({required this.id, required this.title, required this.subtitle,
    required this.category, required this.minutes, required this.color});
  final String id, title, subtitle, category;
  final int minutes;
  final Color color;
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'subtitle': subtitle,
    'category': category, 'minutes': minutes, 'color': color.value};
  factory Habit.fromJson(Map<String, dynamic> j) => Habit(
    id: j['id'], title: j['title'], subtitle: j['subtitle'],
    category: j['category'], minutes: j['minutes'], color: Color(j['color']));
}

class TaskItem {
  TaskItem(this.id, this.title, this.done, this.priority);
  final String id;
  String title;
  bool done;
  String priority;
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'done': done, 'priority': priority};
  factory TaskItem.fromJson(Map<String, dynamic> j) =>
      TaskItem(j['id'], j['title'], j['done'] ?? false, j['priority'] ?? 'معمولی');
}

class AppStore extends ChangeNotifier {
  AppStore._();
  static final instance = AppStore._();
  late SharedPreferences prefs;
  DateTime startDate = DateTime.now();
  int selectedTab = 0;
  List<Habit> habits = [
    Habit(id:'python', title:'پایتون', subtitle:'مفاهیم پایه و حل تمرین', category:'برنامه‌نویسی', minutes:30, color:emerald),
    Habit(id:'javascript', title:'JavaScript', subtitle:'زبان، DOM و API', category:'برنامه‌نویسی', minutes:25, color:emerald),
    Habit(id:'node', title:'Node.js', subtitle:'Backend و Express', category:'برنامه‌نویسی', minutes:20, color:emerald),
    Habit(id:'run', title:'دویدن یا پیاده‌روی', subtitle:'تدریجی و متناسب با آمادگی', category:'ورزش', minutes:25, color:gold),
    Habit(id:'strength', title:'تمرین قدرتی', subtitle:'تمرین وزن بدن', category:'ورزش', minutes:20, color:gold),
    Habit(id:'focus', title:'تمرکز عمیق', subtitle:'مطالعه بدون حواس‌پرتی', category:'ذهن و تمرکز', minutes:20, color:purple),
    Habit(id:'recall', title:'یادآوری فعال', subtitle:'مرور از حافظه و فاصله‌گذاری', category:'ذهن و تمرکز', minutes:10, color:purple),
    Habit(id:'speaking', title:'تمرین فن بیان', subtitle:'بلندخوانی و صحبت بداهه', category:'فن بیان', minutes:15, color:Color(0xFF75B9FF)),
    Habit(id:'review', title:'مرور روزانه', subtitle:'ثبت آموخته‌ها و برنامه فردا', category:'مرور', minutes:10, color:Color(0xFFE89CC8)),
  ];
  List<TaskItem> tasks = [];
  Set<String> completed = {};
  int get dayNumber {
    final a = DateTime(startDate.year, startDate.month, startDate.day);
    final b = DateTime.now();
    return ((DateTime(b.year,b.month,b.day).difference(a).inDays) + 1).clamp(1,90);
  }
  int get percent => ((dayNumber / 90) * 100).round();
  int get doneCount => completed.where((e) => e.startsWith(_dateKey(DateTime.now()))).length;
  String _dateKey(DateTime d) => '${d.year}-${d.month}-${d.day}';
  bool isDone(String id) => completed.contains('${_dateKey(DateTime.now())}_$id');

  Future<void> init() async {
    prefs = await SharedPreferences.getInstance();
    final start = prefs.getString('startDate');
    if (start != null) startDate = DateTime.tryParse(start) ?? DateTime.now();
    final c = prefs.getStringList('completed') ?? [];
    completed = c.toSet();
    final t = prefs.getString('tasks');
    if (t != null) {
      try { tasks = (jsonDecode(t) as List).map((e) => TaskItem.fromJson(e)).toList(); } catch (_) {}
    }
  }
  Future<void> _save() async {
    await prefs.setString('startDate', startDate.toIso8601String());
    await prefs.setStringList('completed', completed.toList());
    await prefs.setString('tasks', jsonEncode(tasks.map((e)=>e.toJson()).toList()));
    notifyListeners();
  }
  Future<void> toggleHabit(String id) async {
    final key = '${_dateKey(DateTime.now())}_$id';
    completed.contains(key) ? completed.remove(key) : completed.add(key);
    await _save();
  }
  Future<void> addTask(String title, String priority) async {
    tasks.insert(0, TaskItem(DateTime.now().microsecondsSinceEpoch.toString(), title, false, priority));
    await _save();
  }
  Future<void> toggleTask(String id) async {
    final t = tasks.firstWhere((e)=>e.id==id); t.done = !t.done; await _save();
  }
  Future<void> deleteTask(String id) async { tasks.removeWhere((e)=>e.id==id); await _save(); }
  Future<void> restart() async {
    startDate = DateTime.now(); completed.clear(); tasks.clear(); await _save();
  }
}

class NoticeService {
  NoticeService._();
  static final instance = NoticeService._();
  final plugin = FlutterLocalNotificationsPlugin();
  Future<void> init() async {
    tz.initializeTimeZones();
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);
    await plugin.initialize(settings);
  }
  Future<bool> requestPermission() async {
    final android = plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? false;
  }
  Future<void> scheduleDaily(TimeOfDay time) async {
    final android = plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, time.hour, time.minute);
    if (scheduled.isBefore(now)) scheduled = scheduled.add(const Duration(days:1));
    await plugin.zonedSchedule(
      90, 'NINETY · وقت عادت امروز', 'فقط یک قدم کوچک؛ عادت امروزت را انجام بده.',
      scheduled, const NotificationDetails(
        android: AndroidNotificationDetails('ninety_daily','یادآوری روزانه',
          channelDescription:'یادآوری عادت‌های برنامه ۹۰ روزه', importance: Importance.high, priority: Priority.high)),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }
}

class NinetyApp extends StatelessWidget {
  const NinetyApp({super.key});
  @override Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner:false, title:'NINETY',
    theme: ThemeData(useMaterial3:true, brightness:Brightness.dark, scaffoldBackgroundColor:bg,
      colorScheme: const ColorScheme.dark(primary:emerald, secondary:gold, surface:panel),
      fontFamily:'Roboto', inputDecorationTheme: InputDecorationTheme(
        filled:true, fillColor:panel2, border:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:BorderSide.none))),
    home: const HomeShell(),
  );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override State<HomeShell> createState()=>_HomeShellState();
}
class _HomeShellState extends State<HomeShell> {
  final store=AppStore.instance;
  @override void initState(){super.initState();store.addListener(_refresh);}
  @override void dispose(){store.removeListener(_refresh);super.dispose();}
  void _refresh(){if(mounted)setState((){});}
  @override Widget build(BuildContext context) {
    final pages=[Dashboard(store:store),HabitsPage(store:store),TasksPage(store:store),InsightsPage(store:store),SettingsPage(store:store)];
    return Scaffold(
      body: SafeArea(child: Column(children:[
        Padding(padding:const EdgeInsets.fromLTRB(20,12,20,10),child:Row(children:[
          Container(width:42,height:42,decoration:BoxDecoration(
            gradient:const LinearGradient(colors:[emerald,gold]),borderRadius:BorderRadius.circular(14)),
            child:const Center(child:Text('۹۰',style:TextStyle(color:bg,fontWeight:FontWeight.w900,fontSize:18)))),
          const SizedBox(width:11),
          const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text('NINETY',style:TextStyle(fontWeight:FontWeight.w900,letterSpacing:2,fontSize:16)),
            Text('YOUR LIFE, IN PROGRESS',style:TextStyle(color:muted,fontSize:9,letterSpacing:1.3))]),
          const Spacer(),
          IconButton(onPressed:() async {final ok=await NoticeService.instance.requestPermission();if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(ok?'اعلان‌ها فعال شدند':'اجازه اعلان فعال نشد')));},
            icon:const Icon(Icons.notifications_none_rounded,color:gold)),
          CircleAvatar(backgroundColor:purple.withOpacity(.2),child:const Text('N',style:TextStyle(color:purple,fontWeight:FontWeight.bold))),
        ])),
        Expanded(child:IndexedStack(index:store.selectedTab,children:pages)),
      ])),
      bottomNavigationBar:NavigationBar(backgroundColor:panel,indicatorColor:emerald.withOpacity(.15),
        selectedIndex:store.selectedTab,onDestinationSelected:(i)=>setState(()=>store.selectedTab=i),
        destinations:const [
          NavigationDestination(icon:Icon(Icons.grid_view_rounded),label:'خانه'),
          NavigationDestination(icon:Icon(Icons.track_changes_rounded),label:'عادت‌ها'),
          NavigationDestination(icon:Icon(Icons.checklist_rounded),label:'کارها'),
          NavigationDestination(icon:Icon(Icons.insights_rounded),label:'گزارش'),
          NavigationDestination(icon:Icon(Icons.tune_rounded),label:'تنظیمات'),
        ]),
    );
  }
}

class PageFrame extends StatelessWidget {
  const PageFrame({super.key,required this.title,required this.subtitle,required this.child});
  final String title,subtitle; final Widget child;
  @override Widget build(BuildContext context)=>SingleChildScrollView(padding:const EdgeInsets.fromLTRB(20,8,20,26),
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(title,style:const TextStyle(fontSize:26,fontWeight:FontWeight.w800)),
      const SizedBox(height:4),Text(subtitle,style:const TextStyle(color:muted,fontSize:12)),
      const SizedBox(height:20),child]));
}
Widget sectionTitle(String title,{String? trailing})=>Padding(padding:const EdgeInsets.only(bottom:12,top:22),
  child:Row(children:[Text(title,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:16)),const Spacer(),
    if(trailing!=null)Text(trailing,style:const TextStyle(color:muted,fontSize:11))]));
Widget surface({required Widget child,EdgeInsets padding=const EdgeInsets.all(16)})=>Container(
  padding:padding,decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(20),border:Border.all(color:line)),child:child);

class Dashboard extends StatelessWidget {
  const Dashboard({super.key,required this.store}); final AppStore store;
  @override Widget build(BuildContext context)=>PageFrame(title:'امروز، فرصت تازه',subtitle:'شنبه، قدم‌های کوچک تو جمع می‌شوند.',child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(
      borderRadius:BorderRadius.circular(24),gradient:const LinearGradient(begin:Alignment.topRight,end:Alignment.bottomLeft,
        colors:[Color(0xFF1E4B3F),Color(0xFF292342),Color(0xFF342D20)])),
      child:Row(children:[
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const Text('THE 90 DAY RESET',style:TextStyle(color:gold,fontSize:10,letterSpacing:1.5,fontWeight:FontWeight.bold)),
          const SizedBox(height:12),Text('روز ${store.dayNumber} از ۹۰',style:const TextStyle(fontSize:26,fontWeight:FontWeight.w900)),
          const SizedBox(height:6),const Text('بهترین نسخه‌ات با قدم‌های کوچک ساخته می‌شود.',style:TextStyle(color:Colors.white70,fontSize:12)),
          const SizedBox(height:16),ClipRRect(borderRadius:BorderRadius.circular(20),child:LinearProgressIndicator(
            value:store.dayNumber/90,minHeight:7,backgroundColor:Colors.white24,color:gold)),
          const SizedBox(height:7),Text('${store.percent}٪ از مسیر تقویمی',style:const TextStyle(color:Colors.white70,fontSize:10)),
        ])),
        const SizedBox(width:12),SizedBox(width:88,height:88,child:Stack(alignment:Alignment.center,children:[
          CircularProgressIndicator(value:store.dayNumber/90,strokeWidth:7,backgroundColor:Colors.white12,color:emerald),
          Text('${store.dayNumber}',style:const TextStyle(fontSize:27,fontWeight:FontWeight.w900))
        ]))
      ])),
    sectionTitle('نمای کلی امروز',trailing:'LIVE OVERVIEW'),
    Row(children:[
      Expanded(child:_metric('عادت انجام‌شده','${store.doneCount}',emerald,Icons.bolt_rounded)),
      const SizedBox(width:10),Expanded(child:_metric('کارهای باز','${store.tasks.where((e)=>!e.done).length}',gold,Icons.pending_actions_rounded)),
      const SizedBox(width:10),Expanded(child:_metric('روزهای مسیر','${store.dayNumber}',purple,Icons.calendar_month_rounded)),
    ]),
    sectionTitle('عادت اصلی امروز',trailing:'DAY 01 · BODY'),
    surface(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[_iconBox(emerald,Icons.directions_walk_rounded),const SizedBox(width:12),
        const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('۱۰ دقیقه پیاده‌روی',style:TextStyle(fontWeight:FontWeight.bold,fontSize:15)),
          SizedBox(height:4),Text('تحرک سبک برای شروعی پایدار',style:TextStyle(color:muted,fontSize:11))])),
        const Text('۱۰ دقیقه',style:TextStyle(color:gold,fontSize:11,fontWeight:FontWeight.bold))]),
      const SizedBox(height:14),const Text('امروز فقط ده دقیقه با سرعت راحت قدم بزن. هدف، ساختن تداوم است نه رکورد زدن.',style:TextStyle(color:muted,fontSize:12,height:1.8)),
      const SizedBox(height:14),SizedBox(width:double.infinity,child:FilledButton.icon(
        style:FilledButton.styleFrom(backgroundColor:store.isDone('walk')?panel2:emerald,foregroundColor:store.isDone('walk')?emerald:bg,
          padding:const EdgeInsets.symmetric(vertical:13),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(13))),
        onPressed:()=>store.toggleHabit('walk'),icon:Icon(store.isDone('walk')?Icons.check_circle:Icons.check_rounded),
        label:Text(store.isDone('walk')?'انجام شد · ثبت شده':'ثبت انجام عادت'))),
    ])),
    sectionTitle('سه ستون زندگی',trailing:'YOUR PILLARS'),
    Row(children:[
      Expanded(child:_pillar('جسمی','سلامتی و انرژی',emerald,Icons.favorite_rounded)),
      const SizedBox(width:9),Expanded(child:_pillar('ذهنی','تمرکز و یادگیری',purple,Icons.psychology_rounded)),
      const SizedBox(width:9),Expanded(child:_pillar('مالی','مدیریت و رشد',gold,Icons.account_balance_wallet_rounded)),
    ])
  ]));
  Widget _metric(String label,String value,Color color,IconData icon)=>surface(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Icon(icon,color:color,size:18),const SizedBox(height:12),Text(value,style:TextStyle(color:color,fontSize:22,fontWeight:FontWeight.w900)),
    Text(label,style:const TextStyle(color:muted,fontSize:10),maxLines:1,overflow:TextOverflow.ellipsis)]));
  Widget _iconBox(Color c,IconData i)=>Container(width:45,height:45,decoration:BoxDecoration(color:c.withOpacity(.14),borderRadius:BorderRadius.circular(14)),child:Icon(i,color:c));
  Widget _pillar(String t,String s,Color c,IconData i)=>surface(padding:const EdgeInsets.all(11),child:Column(children:[
    Icon(i,color:c,size:22),const SizedBox(height:9),Text(t,style:TextStyle(color:c,fontWeight:FontWeight.bold,fontSize:12)),
    const SizedBox(height:3),Text(s,style:const TextStyle(color:muted,fontSize:9),textAlign:TextAlign.center)]));
}

class HabitsPage extends StatelessWidget {
  const HabitsPage({super.key,required this.store});final AppStore store;
  @override Widget build(BuildContext context)=>PageFrame(title:'عادت‌های من',subtitle:'پیوستگی مهم‌تر از بی‌نقص بودن است.',child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    surface(child:Row(children:[const Icon(Icons.auto_awesome,color:gold),const SizedBox(width:10),
      const Expanded(child:Text('در شروع فقط یک عادت اصلی داریم. عادت‌های دیگر در هفته‌های بعد و متناسب با توانت اضافه می‌شوند.',style:TextStyle(fontSize:11,color:muted,height:1.7)))])),
    sectionTitle('حوزه‌های رشد',trailing:'3 PILLARS'),
    _habitCard('walk','۱۰ دقیقه پیاده‌روی','جسمی','تحرک ملایم، هر زمان از روز',emerald,Icons.directions_walk_rounded,store),
    _habitCard('learn','۱۰ دقیقه یادگیری','ذهنی','تمرین یک موضوع کوچک',purple,Icons.menu_book_rounded,store),
    _habitCard('expense','ثبت هزینه‌های امروز','مالی','ثبت مخارج بدون قضاوت',gold,Icons.savings_rounded,store),
    sectionTitle('یادآوری',trailing:'DAILY ROUTINE'),
    surface(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('ساعت ثابتی برای عادت انتخاب کن',style:TextStyle(fontWeight:FontWeight.bold)),
      const SizedBox(height:6),const Text('از تنظیمات می‌توانی یادآوری روزانه بسازی.',style:TextStyle(color:muted,fontSize:11)),
    ]))
  ]));
  Widget _habitCard(String id,String title,String cat,String desc,Color c,IconData icon,AppStore s)=>Padding(padding:const EdgeInsets.only(bottom:10),child:surface(child:Row(children:[
    Container(width:43,height:43,decoration:BoxDecoration(color:c.withOpacity(.13),borderRadius:BorderRadius.circular(13)),child:Icon(icon,color:c)),
    const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(title,style:const TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:3),Text('$cat · $desc',style:const TextStyle(color:muted,fontSize:10))])),
    IconButton(onPressed:()=>s.toggleHabit(id),icon:Icon(s.isDone(id)?Icons.check_circle:Icons.radio_button_unchecked,color:s.isDone(id)?emerald:muted))
  ])));
}

class TasksPage extends StatelessWidget {
  const TasksPage({super.key,required this.store});final AppStore store;
  Future<void> _add(BuildContext context) async {
    final controller=TextEditingController();String priority='معمولی';
    final result=await showDialog<String>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setS)=>AlertDialog(
      backgroundColor:panel,title:const Text('کار جدید'),content:Column(mainAxisSize:MainAxisSize.min,children:[
        TextField(controller:controller,autofocus:true,decoration:const InputDecoration(hintText:'مثلاً مرور درس برنامه‌نویسی')),
        const SizedBox(height:12),DropdownButtonFormField<String>(value:priority,dropdownColor:panel2,decoration:const InputDecoration(labelText:'اولویت'),
          items:['کم','معمولی','زیاد'].map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(),onChanged:(v)=>setS(()=>priority=v??'معمولی'))
      ]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('لغو')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,controller.text.trim()),child:const Text('افزودن'))])));
    if(result!=null&&result.isNotEmpty) await store.addTask(result,priority);
  }
  @override Widget build(BuildContext context)=>PageFrame(title:'کارها و برنامه‌ها',subtitle:'کارهای مهم را از ذهنت بیرون بیاور و ثبت کن.',child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[Expanded(child:surface(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('فهرست کارهای من',style:TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:5),
      Text('${store.tasks.where((t)=>!t.done).length} کار باز · ${store.tasks.where((t)=>t.done).length} انجام‌شده',style:const TextStyle(color:muted,fontSize:11))]))),
      const SizedBox(width:10),FilledButton(onPressed:()=>_add(context),style:FilledButton.styleFrom(backgroundColor:emerald,foregroundColor:bg),child:const Icon(Icons.add))]),
    sectionTitle('امروز',trailing:'MY TASKS'),
    if(store.tasks.isEmpty)surface(child:const Center(child:Padding(padding:EdgeInsets.all(20),child:Text('هنوز کاری ثبت نکردی.\nبا یک کار کوچک شروع کن.',textAlign:TextAlign.center,style:TextStyle(color:muted,height:1.8)))))
    else ...store.tasks.map((t)=>Padding(padding:const EdgeInsets.only(bottom:8),child:surface(padding:const EdgeInsets.symmetric(horizontal:12,vertical:8),child:Row(children:[
      IconButton(onPressed:()=>store.toggleTask(t.id),icon:Icon(t.done?Icons.check_circle:Icons.circle_outlined,color:t.done?emerald:muted)),
      Expanded(child:Text(t.title,style:TextStyle(decoration:t.done?TextDecoration.lineThrough:null,color:t.done?muted:Colors.white))),
      Text(t.priority,style:TextStyle(fontSize:10,color:t.priority=='زیاد'?gold:muted)),
      IconButton(onPressed:()=>store.deleteTask(t.id),icon:const Icon(Icons.close,color:muted,size:18))
    ])))),
  ]));
}

class InsightsPage extends StatelessWidget {
  const InsightsPage({super.key,required this.store});final AppStore store;
  @override Widget build(BuildContext context){
    final done=store.doneCount;final total=store.habits.length;
    return PageFrame(title:'گزارش پیشرفت',subtitle:'پیشرفت را اندازه بگیر، نه اینکه با دیگران مقایسه کنی.',child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      surface(child:Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('مسیر ۹۰ روزه',style:TextStyle(color:muted,fontSize:12)),const SizedBox(height:8),
        Text('${store.percent}٪',style:const TextStyle(fontSize:36,fontWeight:FontWeight.w900,color:emerald)),
        Text('روز ${store.dayNumber} از ۹۰',style:const TextStyle(color:muted,fontSize:11))])),
        SizedBox(width:90,height:90,child:CircularProgressIndicator(value:store.dayNumber/90,strokeWidth:8,color:gold,backgroundColor:line))])),
      sectionTitle('ثبت امروز',trailing:'DAILY CHECK-IN'),
      surface(child:Column(children:[
        _bar('جسمی',store.isDone('walk')?1:0,emerald),
        _bar('ذهنی',store.isDone('learn')?1:0,purple),
        _bar('مالی',store.isDone('expense')?1:0,gold),
        const SizedBox(height:7),Text('$done عادت از $total عادت پایه امروز ثبت شده',style:const TextStyle(color:muted,fontSize:10))
      ])),
      sectionTitle('مرور هفتگی',trailing:'WEEKLY REFLECTION'),
      surface(child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('سه سؤال برای پایان هفته',style:TextStyle(fontWeight:FontWeight.bold)),
        SizedBox(height:10),Text('۱. کدام عادت راحت‌تر انجام شد؟',style:TextStyle(color:muted,fontSize:12)),
        SizedBox(height:7),Text('۲. چه چیزی مانع ادامه مسیر شد؟',style:TextStyle(color:muted,fontSize:12)),
        SizedBox(height:7),Text('۳. هفته بعد چه چیزی را ساده‌تر می‌کنم؟',style:TextStyle(color:muted,fontSize:12)),
      ]))
    ]));
  }
  Widget _bar(String label,int v,Color c)=>Padding(padding:const EdgeInsets.only(bottom:13),child:Row(children:[
    SizedBox(width:50,child:Text(label,style:const TextStyle(fontSize:11,color:muted))),
    Expanded(child:ClipRRect(borderRadius:BorderRadius.circular(20),child:LinearProgressIndicator(value:v.toDouble(),minHeight:8,color:c,backgroundColor:line))),
    const SizedBox(width:10),Text(v==1?'۱۰۰٪':'۰٪',style:TextStyle(color:c,fontSize:10))
  ]));
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key,required this.store});final AppStore store;
  Future<void> _reminder(BuildContext context) async {
    final picked=await showTimePicker(context:context,initialTime:const TimeOfDay(hour:20,minute:0));
    if(picked==null)return;
    await NoticeService.instance.scheduleDaily(picked);
    if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('یادآوری روزانه روی ${picked.format(context)} تنظیم شد.')));
  }
  @override Widget build(BuildContext context)=>PageFrame(title:'تنظیمات',subtitle:'NINETY را مطابق ریتم زندگی خودت تنظیم کن.',child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    surface(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('یادآوری روزانه',style:TextStyle(fontWeight:FontWeight.bold,fontSize:15)),
      const SizedBox(height:6),const Text('یک ساعت انتخاب کن تا هر روز برای عادت‌ها یادآوری دریافت کنی.',style:TextStyle(color:muted,fontSize:11,height:1.7)),
      const SizedBox(height:14),SizedBox(width:double.infinity,child:FilledButton.icon(
        onPressed:()=>_reminder(context),style:FilledButton.styleFrom(backgroundColor:gold,foregroundColor:bg),
        icon:const Icon(Icons.notifications_active_outlined),label:const Text('تنظیم ساعت یادآوری')))
    ])),
    sectionTitle('درباره برنامه',trailing:'NINETY'),
    surface(child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('نسخه ۱.۰.۰',style:TextStyle(fontWeight:FontWeight.bold)),
      SizedBox(height:6),Text('یک همراه برای ساختن عادت‌های کوچک در ۹۰ روز. اطلاعات این نسخه به‌صورت محلی روی دستگاه ذخیره می‌شود.',style:TextStyle(color:muted,fontSize:11,height:1.8))
    ])),
    sectionTitle('شروع دوباره'),
    surface(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('بازنشانی برنامه ۹۰ روزه',style:TextStyle(fontWeight:FontWeight.bold,color:gold)),
      const SizedBox(height:5),const Text('تاریخ شروع، عادت‌های ثبت‌شده و فهرست کارها پاک می‌شود.',style:TextStyle(color:muted,fontSize:11)),
      const SizedBox(height:12),OutlinedButton(onPressed:()async{
        final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(backgroundColor:panel,title:const Text('شروع دوباره؟'),
          content:const Text('همه اطلاعات فعلی این برنامه پاک می‌شود.'),actions:[
            TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('انصراف')),
            FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('بازنشانی'))]));
        if(ok==true){await store.restart();if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('برنامه از روز اول شروع شد.')));}
      },child:const Text('بازنشانی اطلاعات'))
    ]))
  ]));
}
