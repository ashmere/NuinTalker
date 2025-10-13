import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../widgets/aac_grid.dart';
import '../widgets/sentence_builder.dart';

/// Main screen of the AAC app
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  @override
  void initState() {
    super.initState();
    // Initialize camera after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppState>().initializeCamera();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade200,
      appBar: AppBar(
        title: const Text('NuinTalker'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
        actions: [
          Consumer<AppState>(
            builder: (context, appState, _) {
              if (appState.canGoBack) {
                return IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => appState.goBack(),
                  tooltip: 'Go Back',
                );
              }
              return const SizedBox.shrink();
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              // TODO: Navigate to settings
            },
            tooltip: 'Settings',
          ),
        ],
      ),
      body: Consumer<AppState>(
        builder: (context, appState, _) {
          if (appState.currentConfig == null) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          return Column(
            children: [
              // Sentence Builder at the top
              SentenceBuilder(
                selectedItems: appState.selectedItems,
                onClear: () => appState.clearSelection(),
                onSpeak: () => appState.speakSentence(),
                currentGazePoint: appState.currentGazePoint,
              ),

              // AAC Grid
              Expanded(
                child: AACGrid(
                  items: appState.currentItems,
                  columns: appState.currentConfig!.columns,
                  currentGazePoint: appState.currentGazePoint,
                  onItemSelected: (item) => appState.selectItem(item),
                ),
              ),

              // Debug info (optional, can be removed)
              if (appState.currentGazePoint != null)
                Container(
                  padding: const EdgeInsets.all(8.0),
                  color: Colors.black87,
                  child: Text(
                    'Gaze: (${appState.currentGazePoint!.x.toStringAsFixed(0)}, '
                    '${appState.currentGazePoint!.y.toStringAsFixed(0)})',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

