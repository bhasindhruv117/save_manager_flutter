import 'package:flutter/material.dart';
import 'package:save_manager/save_manager.dart';
import 'player_data_module.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SaveManager Example',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: SaveManagerExample(),
    );
  }
}

class SaveManagerExample extends StatefulWidget {
  @override
  _SaveManagerExampleState createState() => _SaveManagerExampleState();
}

class _SaveManagerExampleState extends State<SaveManagerExample> {
  late PlayerDataModule playerData;
  bool isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializeSaveManager();
  }

  Future<void> _initializeSaveManager() async {
    try {
      // Initialize SaveManager with protobuf serializer (default)
      await SaveManager.instance.initialize(
        autoSaveInterval: Duration(seconds: 30), // Auto-save every 30 seconds
        autoSaveEnabled: true,
        saveFileName: 'example_save.dat',
      );

      // Create and register player data module
      playerData = PlayerDataModule();
      SaveManager.instance.registerModule(playerData);

      // Load existing save data
      await SaveManager.instance.loadAllModules();

      setState(() {
        isInitialized = true;
      });

      print('SaveManager initialized successfully!');
    } catch (e) {
      print('Failed to initialize SaveManager: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!isInitialized) {
      return Scaffold(
        appBar: AppBar(title: Text('SaveManager Example')),
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('SaveManager Example'),
        actions: [
          IconButton(
            icon: Icon(Icons.save),
            onPressed: () async {
              await SaveManager.instance.forceSave();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Game saved!')),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Player Data',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            SizedBox(height: 16),
            Text('Name: ${playerData.playerName}'),
            Text('Score: ${playerData.score}'),
            Text('Level: ${playerData.level}'),
            Text('Position: (${playerData.positionX.toStringAsFixed(1)}, ${playerData.positionY.toStringAsFixed(1)})'),
            Text('Achievements: ${playerData.unlockedAchievements.length}'),
            SizedBox(height: 24),
            Text(
              'Actions',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      playerData.updateScore(playerData.score + 100);
                    });
                  },
                  child: Text('Add 100 Score'),
                ),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      playerData.level++;
                      playerData.markDirty();
                    });
                  },
                  child: Text('Level Up'),
                ),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      playerData.updatePosition(
                        (playerData.positionX + 10) % 100,
                        (playerData.positionY + 10) % 100,
                      );
                    });
                  },
                  child: Text('Move Player'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final achievementId = 'achievement_${DateTime.now().millisecondsSinceEpoch}';
                    setState(() {
                      playerData.unlockAchievement(achievementId);
                    });
                  },
                  child: Text('Unlock Achievement'),
                ),
              ],
            ),
            SizedBox(height: 24),
            Text(
              'Save Status',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            SizedBox(height: 8),
            Text(
              playerData.isDirty ? 'Unsaved changes' : 'All changes saved',
              style: TextStyle(
                color: playerData.isDirty ? Colors.orange : Colors.green,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text('Last modified: ${playerData.lastModified.toString()}'),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    // Clean up SaveManager when app closes
    SaveManager.instance.dispose();
    super.dispose();
  }
}
