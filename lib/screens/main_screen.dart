import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../widgets/aac_grid.dart';
import '../widgets/sentence_builder.dart';
import '../widgets/debug_overlay.dart';
import '../widgets/camera_preview_widget.dart';
import '../widgets/status_indicator.dart';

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

                    // Bottom section with camera and status
                    if (appState.currentConfig?.showCameraPreview == true)
                      Container(
                        padding: const EdgeInsets.all(8.0),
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
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            // Camera preview
                            CameraPreviewWidget(
                              cameraController: appState.cameraController,
                            ),
                            const SizedBox(width: 8),
                            
                            // Status indicator next to camera
                            StatusIndicator(
                              faceDetected: appState.faceDetected,
                              blinkDetected: appState.blinkDetected,
                              gazePoint: appState.currentGazePoint,
                            ),
                          ],
                        ),
                      ),
                    
                    // Sentence builder with action buttons above it
                    Container(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        border: Border(
                          top: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Sentence Builder - takes most space
                          Expanded(
                            child: SentenceBuilder(
                              selectedItems: appState.selectedItems,
                              onClear: () => appState.clearSelection(),
                              onSpeak: () => appState.speakSentence(),
                              currentGazePoint: appState.currentGazePoint,
                            ),
                          ),
                          
                          const SizedBox(width: 8),
                          
                          // Action buttons
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Speak button
                              ElevatedButton.icon(
                                onPressed: appState.selectedItems.isEmpty ? null : () => appState.speakSentence(),
                                icon: const Icon(Icons.volume_up, size: 20),
                                label: const Text(
                                  'Speak',
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green.shade600,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  minimumSize: const Size(90, 44),
                                ),
                              ),
                              const SizedBox(width: 6),
                              
                              // Clear button
                              ElevatedButton.icon(
                                onPressed: appState.selectedItems.isEmpty ? null : () => appState.clearSelection(),
                                icon: const Icon(Icons.clear, size: 18),
                                label: const Text(
                                  'Clear',
                                  style: TextStyle(fontSize: 13),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red.shade50,
                                  foregroundColor: Colors.red.shade700,
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                    side: BorderSide(color: Colors.red.shade300),
                                  ),
                                  minimumSize: const Size(80, 44),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    
                    // Bottom bar with app name and back button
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
                          // App title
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
                            TextButton.icon(
                              onPressed: () => appState.goBack(),
                              icon: const Icon(Icons.arrow_back, size: 16),
                              label: const Text(
                                'Back',
                                style: TextStyle(fontSize: 12),
                              ),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                minimumSize: const Size(60, 28),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                
                // Debug overlay on top (gaze cursor only)
                DebugOverlay(
                  gazePoint: appState.currentGazePoint,
                  faceDetected: appState.faceDetected,
                  blinkDetected: appState.blinkDetected,
                  screenSize: MediaQuery.of(context).size,
                  showGazeCursor: appState.currentConfig?.showGazeCursor ?? true,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

