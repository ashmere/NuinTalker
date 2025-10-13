import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../widgets/aac_grid.dart';
import '../widgets/sentence_builder.dart';
import '../widgets/debug_overlay.dart';
import '../widgets/camera_preview_widget.dart';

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
      body: SafeArea(
        child: Consumer<AppState>(
          builder: (context, appState, _) {
            if (appState.currentConfig == null) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            return Stack(
              children: [
                // Main content
                Column(
                  children: [
                    // AAC Grid - takes most of the space
                    Expanded(
                      child: AACGrid(
                        items: appState.currentItems,
                        columns: appState.currentConfig!.columns,
                        currentGazePoint: appState.currentGazePoint,
                        onItemSelected: (item) => appState.selectItem(item),
                        onItemHovered: (item) => appState.updateHoveredItem(item),
                      ),
                    ),

                    // Compact bottom bar with camera preview, sentence builder, and title
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 8,
                            offset: const Offset(0, -2),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Camera preview and sentence builder row
                          Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                // Camera preview (if enabled)
                                if (appState.currentConfig?.showCameraPreview == true) ...[
                                  CameraPreviewWidget(
                                    cameraController: appState.cameraController,
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                
                                // Sentence Builder - takes remaining space
                                Expanded(
                                  child: SentenceBuilder(
                                    selectedItems: appState.selectedItems,
                                    onClear: () => appState.clearSelection(),
                                    onSpeak: () => appState.speakSentence(),
                                    currentGazePoint: appState.currentGazePoint,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          
                          // Minimal footer with app title and controls
                          Container(
                            height: 36,
                            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              border: Border(
                                top: BorderSide(color: Colors.grey.shade300),
                              ),
                            ),
                            child: Row(
                              children: [
                                // App title - small
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.shade700,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text(
                                    'NuinTalker',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                
                                const Spacer(),
                                
                                // Back button (when in category)
                                if (appState.canGoBack)
                                  IconButton(
                                    icon: const Icon(Icons.arrow_back, size: 18),
                                    onPressed: () => appState.goBack(),
                                    tooltip: 'Go Back',
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                      minWidth: 32,
                                      minHeight: 32,
                                    ),
                                  ),
                                
                                // Debug info removed - now in debug overlay
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                
                // Debug overlay on top
                DebugOverlay(
                  gazePoint: appState.currentGazePoint,
                  faceDetected: appState.faceDetected,
                  blinkDetected: appState.blinkDetected,
                  screenSize: MediaQuery.of(context).size,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

