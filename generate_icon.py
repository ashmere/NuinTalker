#!/usr/bin/env python3
"""
Generate app icon for NuinTalker
Represents the ash tree (Nuin in Gaelic/Ogham) and communication
"""

from PIL import Image, ImageDraw, ImageFont
import os

def create_icon():
    # Create directory if it doesn't exist
    os.makedirs('assets/icon', exist_ok=True)
    
    # Icon size for the main icon
    size = 1024
    
    # Colors
    forest_green = (46, 125, 50)      # Deep forest green for ash tree
    light_green = (129, 199, 132)     # Lighter green for highlights
    white = (255, 255, 255)
    blue = (33, 150, 243)              # Communication blue
    
    # Create main icon (full size with background)
    img = Image.new('RGB', (size, size), forest_green)
    draw = ImageDraw.Draw(img)
    
    # Draw stylized ash tree
    # Tree trunk
    trunk_width = size // 8
    trunk_height = size // 3
    trunk_x = size // 2 - trunk_width // 2
    trunk_y = size - trunk_height - size // 6
    draw.rectangle(
        [trunk_x, trunk_y, trunk_x + trunk_width, trunk_y + trunk_height],
        fill=(101, 67, 33)  # Brown trunk
    )
    
    # Tree canopy (ash tree has a rounded crown)
    # Main canopy circle
    canopy_radius = size // 3
    canopy_center = (size // 2, size // 2 - size // 10)
    draw.ellipse(
        [
            canopy_center[0] - canopy_radius,
            canopy_center[1] - canopy_radius,
            canopy_center[0] + canopy_radius,
            canopy_center[1] + canopy_radius
        ],
        fill=light_green
    )
    
    # Additional canopy details (ash leaves are compound)
    # Left branch
    left_canopy = (size // 3, size // 2 - size // 15)
    draw.ellipse(
        [
            left_canopy[0] - canopy_radius // 2,
            left_canopy[1] - canopy_radius // 2,
            left_canopy[0] + canopy_radius // 2,
            left_canopy[1] + canopy_radius // 2
        ],
        fill=light_green
    )
    
    # Right branch
    right_canopy = (size * 2 // 3, size // 2 - size // 15)
    draw.ellipse(
        [
            right_canopy[0] - canopy_radius // 2,
            right_canopy[1] - canopy_radius // 2,
            right_canopy[0] + canopy_radius // 2,
            right_canopy[1] + canopy_radius // 2
        ],
        fill=light_green
    )
    
    # Add communication element: speech bubble/eye symbol
    # Eye symbol (representing eye tracking)
    eye_center = (size // 2, size // 2 - size // 10)
    eye_radius = size // 12
    
    # White of eye
    draw.ellipse(
        [
            eye_center[0] - eye_radius,
            eye_center[1] - eye_radius // 2,
            eye_center[0] + eye_radius,
            eye_center[1] + eye_radius // 2
        ],
        fill=white,
        outline=forest_green,
        width=size // 80
    )
    
    # Pupil
    pupil_radius = eye_radius // 3
    draw.ellipse(
        [
            eye_center[0] - pupil_radius,
            eye_center[1] - pupil_radius,
            eye_center[0] + pupil_radius,
            eye_center[1] + pupil_radius
        ],
        fill=blue
    )
    
    # Add letter "N" for Nuin at the bottom
    try:
        # Try to use a nice font, fallback to default if not available
        font_size = size // 6
        try:
            font = ImageFont.truetype("/System/Library/Fonts/Helvetica.ttc", font_size)
        except:
            try:
                font = ImageFont.truetype("/System/Library/Fonts/SFNSDisplay.ttf", font_size)
            except:
                font = ImageFont.load_default()
        
        text = "N"
        # Get text bounding box
        bbox = draw.textbbox((0, 0), text, font=font)
        text_width = bbox[2] - bbox[0]
        text_height = bbox[3] - bbox[1]
        
        text_x = (size - text_width) // 2
        text_y = size - text_height - size // 15
        
        # Draw text with outline for better visibility
        draw.text((text_x, text_y), text, fill=white, font=font, stroke_width=size//150, stroke_fill=forest_green)
    except Exception as e:
        print(f"Could not add text: {e}")
    
    # Save main icon
    img.save('assets/icon/app_icon.png', 'PNG')
    print("✓ Created app_icon.png (1024x1024)")
    
    # Create adaptive icon foreground (transparent background)
    img_fg = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    draw_fg = ImageDraw.Draw(img_fg)
    
    # Draw the same tree but without background
    # Tree trunk
    draw_fg.rectangle(
        [trunk_x, trunk_y, trunk_x + trunk_width, trunk_y + trunk_height],
        fill=(101, 67, 33)
    )
    
    # Canopy
    draw_fg.ellipse(
        [
            canopy_center[0] - canopy_radius,
            canopy_center[1] - canopy_radius,
            canopy_center[0] + canopy_radius,
            canopy_center[1] + canopy_radius
        ],
        fill=light_green
    )
    
    draw_fg.ellipse(
        [
            left_canopy[0] - canopy_radius // 2,
            left_canopy[1] - canopy_radius // 2,
            left_canopy[0] + canopy_radius // 2,
            left_canopy[1] + canopy_radius // 2
        ],
        fill=light_green
    )
    
    draw_fg.ellipse(
        [
            right_canopy[0] - canopy_radius // 2,
            right_canopy[1] - canopy_radius // 2,
            right_canopy[0] + canopy_radius // 2,
            right_canopy[1] + canopy_radius // 2
        ],
        fill=light_green
    )
    
    # Eye
    draw_fg.ellipse(
        [
            eye_center[0] - eye_radius,
            eye_center[1] - eye_radius // 2,
            eye_center[0] + eye_radius,
            eye_center[1] + eye_radius // 2
        ],
        fill=white,
        outline=forest_green,
        width=size // 80
    )
    
    draw_fg.ellipse(
        [
            eye_center[0] - pupil_radius,
            eye_center[1] - pupil_radius,
            eye_center[0] + pupil_radius,
            eye_center[1] + pupil_radius
        ],
        fill=blue
    )
    
    # N letter
    try:
        draw_fg.text((text_x, text_y), text, fill=white, font=font, stroke_width=size//150, stroke_fill=forest_green)
    except:
        pass
    
    # Save foreground icon
    img_fg.save('assets/icon/app_icon_foreground.png', 'PNG')
    print("✓ Created app_icon_foreground.png (1024x1024)")
    
    print("\n✅ Icon generation complete!")
    print("\nNext steps:")
    print("1. Run: flutter pub get")
    print("2. Run: dart run flutter_launcher_icons")
    print("3. Build and install the app to see the new icon")

if __name__ == '__main__':
    try:
        create_icon()
    except ImportError:
        print("❌ Error: PIL (Pillow) is not installed")
        print("\nTo install Pillow, run:")
        print("  pip3 install Pillow")
        print("\nOr if using conda:")
        print("  conda install pillow")

