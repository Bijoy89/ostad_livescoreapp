import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:livescoreapp/sign_In_screen.dart';

import 'google_auth_service.dart';
import 'local_notification_service..dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<CricketMatch> _cricketMatches = [];
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  BannerAd? _bannerAd;

  @override
  void initState() {
    super.initState();
    FirebaseCrashlytics.instance.log('Entering into home screen');
  }

  void _loadAd() async {
    // Get an AnchoredAdaptiveBannerAdSize before loading the ad.
    final size = await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(
      MediaQuery.sizeOf(context).width.truncate(),
    );

    if (size == null) {
      // Unable to get width of anchored banner.
      return;
    }

    BannerAd(
      adUnitId: 'ca-app-pub-3940256099942544/9214589741',
      request: const AdRequest(),
      size: size,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          // Called when an ad is successfully received.
          debugPrint("Ad was loaded.");
          setState(() {
            _bannerAd = ad as BannerAd;
          });
        },
        onAdFailedToLoad: (ad, err) {
          // Called when an ad request failed.
          debugPrint("Ad failed to load with error: $err");
          ad.dispose();
        },
      ),
    ).load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }


  // @override
  // void initState() {
  //   super.initState();
  //   _fetchFootballMatches();
  // }
  //
  // Future<void> _fetchFootballMatches() async {
  //   _footballMatches.clear();
  //   QuerySnapshot<Map<String, dynamic>> snapshot = await _firestore
  //       .collection('football')
  //       .get();
  //   for (QueryDocumentSnapshot<Map<String, dynamic>> doc in snapshot.docs) {
  //     _footballMatches.add(FootballMatch.fromJson(doc.data()));
  //   }
  //   setState(() {});
  // }



  @override
  Widget build(BuildContext context) {

    if (_bannerAd == null) {
      _loadAd();
    }
    final user = FirebaseAuth.instance.currentUser;

    final displayName =
        user?.email ??
            user?.phoneNumber ??
            'Guest';

    return Scaffold(
      appBar: AppBar(
        title: Text('Cricket Live Score $displayName'),

        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final currentUser =
                  FirebaseAuth.instance.currentUser;

              await FirebaseAnalytics.instance.logEvent(
                name: 'logout',
                parameters: {
                  'userId': currentUser?.uid ?? 'unknown',
                  'login_method': currentUser?.email != null
                      ? 'email'
                      : currentUser?.phoneNumber != null
                      ? 'phone'
                      : 'unknown',
                },
              );
              //forcefully exception
              //  throw Exception('My exception');
              await FirebaseAuth.instance.signOut();

              await GoogleAuthService.signOut();

              if (!mounted) return;

              Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (_) => const SignInScreen(),
                  ),
                      (_) => false,
              );},
          ),
        ],
      ),
      body: Column(
        children: [
          if (_bannerAd != null)
            SafeArea(
              child: SizedBox(
                width: _bannerAd!.size.width.toDouble(),
                height: _bannerAd!.size.height.toDouble(),
                child: AdWidget(ad: _bannerAd!),
              ),
            ),

          Expanded(
            child: StreamBuilder(
              stream: _firestore.collection('cricket').snapshots(),
              builder: (context, asyncSnapshot) {
                if (asyncSnapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }

                if (asyncSnapshot.hasError) {
                  return Center(child: Text('Error: ${asyncSnapshot.error}'));
                }

                if (asyncSnapshot.hasData) {
                  _cricketMatches.clear();
                  for (QueryDocumentSnapshot<Map<String, dynamic>> doc
                  in asyncSnapshot.data!.docs) {
                    _cricketMatches.add(CricketMatch.fromJson(doc.id,doc.data()));
                  }

                  return _buildListView();
                }

                return SizedBox();
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showMatchDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildListView() {
    return ListView.separated(
      itemCount: _cricketMatches.length,
      itemBuilder: (context, index) {
        final match = _cricketMatches[index];

        return ListTile(
          leading: CircleAvatar(
            radius: 8,
            backgroundColor: match.isRunning ? Colors.green : Colors.grey,
          ),
          title: Text('${match.team1Name} vs ${match.team2Name}'),
          subtitle: Text('Winner Team: ${match.winnerTeam}'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${match.team1Runs}/${match.team1Wickets} - '
                    '${match.team2Runs}/${match.team2Wickets}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              IconButton(
                icon: const Icon(Icons.edit, color: Colors.blue),
                onPressed: () => _showMatchDialog(match: match),
              ),
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () => _deleteMatch(match.id),
              ),
            ],
          ),
        );
      },
      separatorBuilder: (_, __) => const Divider(),
    );
  }

  //  ADD / UPDATE

  void _showMatchDialog({CricketMatch? match}) {
    final team1Controller =
    TextEditingController(text: match?.team1Name ?? '');
    final team2Controller =
    TextEditingController(text: match?.team2Name ?? '');
    final r1Controller =
    TextEditingController(text: match?.team1Runs.toString() ?? '0');
    final w1Controller =
    TextEditingController(text: match?.team1Wickets.toString() ?? '0');
    final r2Controller =
    TextEditingController(text: match?.team2Runs.toString() ?? '0');
    final w2Controller =
    TextEditingController(text: match?.team2Wickets.toString() ?? '0');

    bool isRunning = match?.isRunning ?? true;

    showDialog(
      context: context,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: Text(match == null ? 'Add Match' : 'Update Match'),
              content: SingleChildScrollView(
                child: Column(
                  children: [
                    TextField(controller: team1Controller, decoration: const InputDecoration(labelText: 'Team 1')),
                    TextField(controller: team2Controller, decoration: const InputDecoration(labelText: 'Team 2')),
                    TextField(controller: r1Controller, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Team 1 Runs')),
                    TextField(controller: w1Controller, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Team 1 Wickets')),
                    TextField(controller: r2Controller, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Team 2 Runs')),
                    TextField(controller: w2Controller, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Team 2 Wickets')),
                    SwitchListTile(
                      title: const Text('Match Running'),
                      value: isRunning,
                      onChanged: (v) => setStateDialog(() => isRunning = v),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  child: Text(match == null ? 'Add' : 'Update'),
                  onPressed: () async {
                    int r1 = int.parse(r1Controller.text);
                    int r2 = int.parse(r2Controller.text);

                    final data = {
                      'team1_name': team1Controller.text,
                      'team2_name': team2Controller.text,
                      'team1_runs': r1,
                      'team1_wickets': int.parse(w1Controller.text),
                      'team2_runs': r2,
                      'team2_wickets': int.parse(w2Controller.text),
                      'is_running': isRunning,
                      'winner_team':
                      r1 == r2 ? 'Draw' : (r1 > r2 ? team1Controller.text : team2Controller.text),
                    };

                    if (match == null) {
                      await _firestore.collection('cricket').add(data);
                    } else {
                      await _firestore.collection('cricket').doc(match.id).update(data);
                    }
                    //LOCAL NOTIFICATION
                    await LocalNotificationService.showNotification(
                      title: match == null ? 'New Match Added' : 'Match Updated',
                      body:
                      '${team1Controller.text} vs ${team2Controller.text} - Score: $r1/${w1Controller.text} vs $r2/${w2Controller.text}',
                    );

                    Navigator.pop(context);
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  // DELETE

  void _deleteMatch(String id) async {
    await _firestore.collection('cricket').doc(id).delete();
  }
}

//model
class CricketMatch {
  final String id;
  final String team1Name;
  final String team2Name;
  final int team1Runs;
  final int team1Wickets;
  final int team2Runs;
  final int team2Wickets;
  final bool isRunning;
  final String winnerTeam;

  CricketMatch({
    required this.id,
    required this.team1Name,
    required this.team2Name,
    required this.team1Runs,
    required this.team1Wickets,
    required this.team2Runs,
    required this.team2Wickets,
    required this.isRunning,
    required this.winnerTeam,
  });

  factory CricketMatch.fromJson(String id, Map<String, dynamic> json) {
    return CricketMatch(
      id: id,
      team1Name: json['team1_name'] ?? '',
      team2Name: json['team2_name'] ?? '',
      team1Runs: (json['team1_runs'] ?? 0).toInt(),
      team1Wickets: (json['team1_wickets'] ?? 0).toInt(),
      team2Runs: (json['team2_runs'] ?? 0).toInt(),
      team2Wickets: (json['team2_wickets'] ?? 0).toInt(),
      isRunning: json['is_running'] ?? false,
      winnerTeam: json['winner_team'] ?? 'Pending',
    );
  }
}

