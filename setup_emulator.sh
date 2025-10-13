#!/bin/bash

# NuinTalker Android Emulator Setup Script
# This script sets up Android SDK, accepts licenses, creates an emulator, and runs the app

set -e  # Exit on error

echo "🚀 NuinTalker Emulator Setup Script"
echo "===================================="
echo ""

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Detect Android SDK location
SDK_LOCATIONS=(
    "$HOME/Library/Android/sdk"
    "$HOME/Android/Sdk"
    "/usr/local/android-sdk"
)

ANDROID_SDK=""
for location in "${SDK_LOCATIONS[@]}"; do
    if [ -d "$location" ]; then
        ANDROID_SDK="$location"
        break
    fi
done

if [ -z "$ANDROID_SDK" ]; then
    echo -e "${RED}❌ Android SDK not found!${NC}"
    echo "Please complete Android Studio setup wizard first."
    echo "The SDK should install to: $HOME/Library/Android/sdk"
    exit 1
fi

echo -e "${GREEN}✓ Found Android SDK at: $ANDROID_SDK${NC}"

# Set environment variables
export ANDROID_HOME="$ANDROID_SDK"
export PATH="$PATH:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator"

# Check if sdkmanager exists
SDKMANAGER="$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager"
if [ ! -f "$SDKMANAGER" ]; then
    # Try alternative location
    SDKMANAGER="$ANDROID_HOME/tools/bin/sdkmanager"
    if [ ! -f "$SDKMANAGER" ]; then
        echo -e "${YELLOW}⚠️  sdkmanager not found in expected locations${NC}"
        echo "Looking for cmdline-tools..."
        
        # Download and install cmdline-tools if needed
        if [ ! -d "$ANDROID_HOME/cmdline-tools" ]; then
            echo -e "${BLUE}📦 Downloading Android Command Line Tools...${NC}"
            mkdir -p "$ANDROID_HOME/cmdline-tools"
            cd "$ANDROID_HOME/cmdline-tools"
            
            # Download for Mac ARM
            curl -o commandlinetools.zip https://dl.google.com/android/repository/commandlinetools-mac-11076708_latest.zip
            unzip -q commandlinetools.zip
            mv cmdline-tools latest
            rm commandlinetools.zip
            
            SDKMANAGER="$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager"
        fi
    fi
fi

echo -e "${GREEN}✓ SDK Manager found${NC}"

# Configure Flutter to use Android SDK
echo -e "${BLUE}📱 Configuring Flutter...${NC}"
flutter config --android-sdk "$ANDROID_HOME"

# Accept Android licenses
echo -e "${BLUE}📜 Accepting Android licenses...${NC}"
yes | "$SDKMANAGER" --licenses 2>/dev/null || true

# Install necessary SDK components
echo -e "${BLUE}📦 Installing Android SDK components...${NC}"
"$SDKMANAGER" \
    "platform-tools" \
    "platforms;android-34" \
    "build-tools;34.0.0" \
    "system-images;android-34;google_apis;arm64-v8a" \
    "emulator" \
    2>/dev/null || echo "Some components may already be installed"

echo -e "${GREEN}✓ SDK components installed${NC}"

# Create AVD (Android Virtual Device)
EMULATOR_NAME="NuinTalker_Emulator"
AVD_DIR="$HOME/.android/avd"

echo -e "${BLUE}📱 Setting up Android emulator: $EMULATOR_NAME${NC}"

# Delete existing emulator if it exists
if [ -d "$AVD_DIR/${EMULATOR_NAME}.avd" ]; then
    echo "Removing existing emulator..."
    "$ANDROID_HOME/cmdline-tools/latest/bin/avdmanager" delete avd -n "$EMULATOR_NAME" 2>/dev/null || true
fi

# Create new emulator with tablet configuration
echo "Creating new emulator (this may take a moment)..."
echo "no" | "$ANDROID_HOME/cmdline-tools/latest/bin/avdmanager" create avd \
    -n "$EMULATOR_NAME" \
    -k "system-images;android-34;google_apis;arm64-v8a" \
    -d "pixel_7_pro" \
    -f

echo -e "${GREEN}✓ Emulator created: $EMULATOR_NAME${NC}"

# Configure emulator for better performance
AVD_CONFIG="$AVD_DIR/${EMULATOR_NAME}.avd/config.ini"
if [ -f "$AVD_CONFIG" ]; then
    echo "Configuring emulator settings..."
    
    # Add camera support for front camera
    if ! grep -q "hw.camera.front" "$AVD_CONFIG"; then
        echo "hw.camera.front=emulated" >> "$AVD_CONFIG"
    fi
    
    # Enable hardware acceleration
    if ! grep -q "hw.gpu.enabled" "$AVD_CONFIG"; then
        echo "hw.gpu.enabled=yes" >> "$AVD_CONFIG"
    fi
    
    # Set reasonable RAM
    if ! grep -q "hw.ramSize" "$AVD_CONFIG"; then
        echo "hw.ramSize=2048" >> "$AVD_CONFIG"
    fi
fi

echo -e "${GREEN}✓ Emulator configured${NC}"

# Start the emulator
echo -e "${BLUE}🚀 Starting emulator...${NC}"
echo "This will take a minute the first time..."

"$ANDROID_HOME/emulator/emulator" -avd "$EMULATOR_NAME" \
    -camera-front webcam0 \
    -no-snapshot-load \
    -gpu auto &

EMULATOR_PID=$!
echo "Emulator starting with PID: $EMULATOR_PID"

# Wait for emulator to boot
echo "Waiting for emulator to boot..."
timeout=300  # 5 minutes timeout
elapsed=0

while [ $elapsed -lt $timeout ]; do
    if "$ANDROID_HOME/platform-tools/adb" shell getprop sys.boot_completed 2>/dev/null | grep -q "1"; then
        echo -e "${GREEN}✓ Emulator is ready!${NC}"
        break
    fi
    
    echo -n "."
    sleep 5
    elapsed=$((elapsed + 5))
done

if [ $elapsed -ge $timeout ]; then
    echo -e "${RED}❌ Emulator took too long to start${NC}"
    exit 1
fi

echo ""
echo -e "${GREEN}✓ Emulator is fully booted${NC}"

# Wait a bit more for full initialization
echo "Waiting for system to stabilize..."
sleep 10

# Check Flutter doctor
echo -e "${BLUE}🔍 Checking Flutter configuration...${NC}"
flutter doctor -v

# Install and run the app
echo ""
echo -e "${BLUE}📱 Installing and running NuinTalker...${NC}"
echo ""

flutter run -d emulator-5554

echo ""
echo -e "${GREEN}✅ Setup complete!${NC}"
echo ""
echo "Emulator commands:"
echo "  - Stop emulator: adb -s emulator-5554 emu kill"
echo "  - Restart app: flutter run -d emulator-5554"
echo "  - View logs: flutter logs"
echo ""

