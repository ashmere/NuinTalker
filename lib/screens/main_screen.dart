import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../models/aac_config.dart';
import '../models/aac_item.dart';
import '../widgets/aac_grid.dart';
import '../widgets/sentence_builder.dart';
import '../widgets/debug_overlay.dart';
import '../widgets/camera_preview_widget.dart';
import '../widgets/status_indicator.dart';
import 'settings_screen.dart';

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
                // Main content - use LayoutBuilder to calculate available space
                LayoutBuilder(
                  builder: (context, constraints) {
                    // Calculate fixed heights of UI elements
                    const double actionButtonsHeight = 60.0; // Speak/Clear/Selector buttons
                    const double sentenceBuilderHeight = 80.0; // Sentence box
                    const double bottomBarHeight = 56.0; // App title/home/settings
                    const double cameraPreviewHeight = 112.0; // Camera preview + padding (increased for dual display)
                    const double statusIndicatorHeight = 112.0; // Status indicator + padding (increased)
                    const double padding = 48.0; // Total padding (increased for safety)
                    
                    // Calculate total height used by fixed elements
                    double fixedHeight = actionButtonsHeight + sentenceBuilderHeight + bottomBarHeight + padding;
                    if (appState.showCameraPreview) {
                      fixedHeight += cameraPreviewHeight;
                    } else if (appState.showStatusIndicator) {
                      fixedHeight += statusIndicatorHeight;
                    }
                    
                    // Available height for grid
                    final double availableHeight = constraints.maxHeight - fixedHeight;
                    
                    return Column(
                      children: [
                        // AAC Grid - constrained to available height
                        SizedBox(
                          height: availableHeight,
                          child: AACGrid(
                            items: _getLimitedItems(appState),
                            columns: appState.gridColumns,
                            currentGazePoint: appState.currentGazePoint,
                            onItemSelected: (item) => appState.selectItem(item),
                            onItemHovered: (item) => appState.updateHoveredItem(item),
                            dwellTime: Duration(milliseconds: (appState.dwellTime * 1000).round()),
                          ),
                        ),

                    // Camera preview section (controlled by settings)
                    if (appState.showCameraPreview)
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
                    
                    // Status indicator section (when camera not shown)
                    if (!appState.showCameraPreview && appState.showStatusIndicator)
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
                        child: StatusIndicator(
                          faceDetected: appState.faceDetected,
                          blinkDetected: appState.blinkDetected,
                          gazePoint: appState.currentGazePoint,
                        ),
                      ),
                    
                    // Action buttons and sentence builder section
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        border: Border(
                          top: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Action buttons row - equal width buttons
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final maxWidth = constraints.maxWidth.clamp(0.0, 900.0);
                              final buttonWidth = (maxWidth - 36) / 4; // 4 buttons, 12px gap each
                              
                              return Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  // Speak button
                                  SizedBox(
                                    width: buttonWidth,
                                    child: ElevatedButton.icon(
                                      onPressed: appState.selectedItems.isEmpty ? null : () => appState.speakSentence(),
                                      icon: const Icon(Icons.volume_up, size: 22),
                                      label: const Text(
                                        'Speak',
                                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green.shade600,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        minimumSize: const Size(0, 56),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  
                                  // Clear button
                                  SizedBox(
                                    width: buttonWidth,
                                    child: ElevatedButton.icon(
                                      onPressed: appState.selectedItems.isEmpty ? null : () => appState.clearSelection(),
                                      icon: const Icon(Icons.clear, size: 20),
                                      label: const Text(
                                        'Clear',
                                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.red.shade50,
                                        foregroundColor: Colors.red.shade700,
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(8),
                                          side: BorderSide(color: Colors.red.shade300, width: 2),
                                        ),
                                        minimumSize: const Size(0, 56),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  
                                  // Selection method toggle button
                                  SizedBox(
                                    width: buttonWidth,
                                    child: ElevatedButton.icon(
                                      onPressed: () => appState.toggleSelectionMethod(),
                                      icon: Icon(
                                        appState.selectionMethod == SelectionMethod.blink 
                                          ? Icons.visibility_off 
                                          : appState.selectionMethod == SelectionMethod.mouth
                                            ? Icons.mood
                                            : Icons.timer,
                                        size: 20,
                                      ),
                                      label: Text(
                                        appState.selectionMethod == SelectionMethod.blink 
                                          ? 'Blink' 
                                          : appState.selectionMethod == SelectionMethod.mouth
                                            ? 'Mouth'
                                            : 'Dwell',
                                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.blue.shade600,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        minimumSize: const Size(0, 56),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  
                                  // Movement method toggle button
                                  SizedBox(
                                    width: buttonWidth,
                                    child: ElevatedButton.icon(
                                      onPressed: () => appState.toggleMovementMethod(),
                                      icon: Icon(
                                        appState.movementMethod == MovementMethod.eye 
                                          ? Icons.remove_red_eye 
                                          : Icons.face,
                                        size: 20,
                                      ),
                                      label: Text(
                                        appState.movementMethod == MovementMethod.eye ? 'Eye' : 'Head',
                                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.purple.shade600,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        minimumSize: const Size(0, 56),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                          
                          const SizedBox(height: 12),
                          
                          // Sentence Builder - full width
                          SentenceBuilder(
                            selectedItems: appState.selectedItems,
                            onClear: () => appState.clearSelection(),
                            onSpeak: () => appState.speakSentence(),
                            currentGazePoint: appState.currentGazePoint,
                            selectionMethod: appState.selectionMethod,
                          ),
                        ],
                      ),
                    ),
                    
                    // Bottom bar with app name and navigation
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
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
                          
                          // Home/Back button (always visible when in category)
                          if (appState.canGoBack)
                            ElevatedButton.icon(
                              onPressed: () => appState.goHome(),
                              icon: const Icon(Icons.home, size: 20),
                              label: const Text(
                                'HOME',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue.shade600,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                minimumSize: const Size(120, 48),
                              ),
                            ),
                          
                          // Settings button - bottom right
                          IconButton(
                            onPressed: () => _openSettings(context, appState),
                            icon: const Icon(Icons.settings),
                            color: Colors.blue.shade700,
                            iconSize: 28,
                            tooltip: 'Settings',
                          ),
                        ],
                      ),
                    ),
                  ],
                );
                  },
                ),
                
                // Debug overlay on top (controlled by settings)
                DebugOverlay(
                  gazePoint: appState.currentGazePoint,
                  faceDetected: appState.faceDetected,
                  blinkDetected: appState.blinkDetected,
                  screenSize: MediaQuery.of(context).size,
                  showGazeCursor: appState.showGazeCursor,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
  
  /// Limits items to fit the configured grid size
  List<AACItem> _getLimitedItems(AppState appState) {
    final maxItems = appState.gridColumns * appState.gridRows;
    if (appState.currentItems.length <= maxItems) {
      return appState.currentItems;
    }
    return appState.currentItems.sublist(0, maxItems);
  }
  
  /// Opens the settings screen
  void _openSettings(BuildContext context, AppState appState) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => SettingsScreen(
          currentColumns: appState.gridColumns,
          currentRows: appState.gridRows,
          showCameraPreview: appState.showCameraPreview,
          showGazeCursor: appState.showGazeCursor,
          showStatusIndicator: appState.showStatusIndicator,
          eyeTrackingSensitivity: appState.eyeTrackingSensitivity,
          cameraResolution: appState.cameraResolution,
          cameraFrameSkip: appState.cameraFrameSkip,
          dwellTime: appState.dwellTime,
          onSave: (columns, rows, showCameraPreview, showGazeCursor, showStatusIndicator, sensitivity, resolution, frameSkip, dwellTime) {
            appState.updateGridSettings(columns, rows, showCameraPreview, showGazeCursor, showStatusIndicator, sensitivity, resolution, frameSkip, dwellTime);
          },
        ),
      ),
    );
  }
}

