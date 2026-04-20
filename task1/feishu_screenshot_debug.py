#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Feishu Window Screenshot Debug Script
Step-by-step debugging with detailed output
"""

import sys
import os
import time
import ctypes
from ctypes.wintypes import *
from PIL import Image, ImageDraw, ImageFont

print("=" * 60)
print("Feishu Window Screenshot Debug Script")
print("=" * 60)

# ============================================================================
# Step 1: Check and install required packages
# ============================================================================
print("\n" + "=" * 60)
print("Step 1: Checking required packages")
print("=" * 60)

required_packages = ['pywin32', 'psutil', 'Pillow']
missing_packages = []

try:
    import psutil
    print("✓ psutil is installed")
except ImportError:
    print("✗ psutil is NOT installed")
    missing_packages.append('psutil')

try:
    import win32gui
    import win32process
    import win32con
    print("✓ pywin32 (win32gui) is installed")
except ImportError:
    print("✗ pywin32 is NOT installed")
    missing_packages.append('pywin32')

try:
    from PIL import ImageGrab
    print("✓ Pillow (PIL) is installed")
except ImportError:
    print("✗ Pillow is NOT installed")
    missing_packages.append('Pillow')

if missing_packages:
    print(f"\nMissing packages: {missing_packages}")
    print(f"Please install them with: pip install {' '.join(missing_packages)}")
    # sys.exit(1)
else:
    print("\n✓ All required packages are installed!")

# ============================================================================
# Step 2: Define Windows API functions
# ============================================================================
print("\n" + "=" * 60)
print("Step 2: Defining Windows API functions")
print("=" * 60)

try:
    user32 = ctypes.windll.user32
    dwmapi = ctypes.windll.dwmapi
    
    # GetWindowRect
    user32.GetWindowRect.argtypes = [HWND, ctypes.POINTER(RECT)]
    user32.GetWindowRect.restype = BOOL
    
    # DwmGetWindowAttribute (for extended frame bounds)
    DWMWA_EXTENDED_FRAME_BOUNDS = 9
    
    # EnumWindows
    user32.EnumWindows.argtypes = [ctypes.WINFUNCTYPE(BOOL, HWND, LPARAM), LPARAM]
    user32.EnumWindows.restype = BOOL
    
    # GetWindowText
    user32.GetWindowTextLengthW.argtypes = [HWND]
    user32.GetWindowTextLengthW.restype = ctypes.c_int
    
    user32.GetWindowTextW.argtypes = [HWND, LPWSTR, ctypes.c_int]
    user32.GetWindowTextW.restype = ctypes.c_int
    
    # IsWindowVisible
    user32.IsWindowVisible.argtypes = [HWND]
    user32.IsWindowVisible.restype = BOOL
    
    # GetWindowThreadProcessId
    user32.GetWindowThreadProcessId.argtypes = [HWND, ctypes.POINTER(DWORD)]
    user32.GetWindowThreadProcessId.restype = DWORD
    
    # SetForegroundWindow
    user32.SetForegroundWindow.argtypes = [HWND]
    user32.SetForegroundWindow.restype = BOOL
    
    # ShowWindow
    SW_SHOW = 5
    SW_RESTORE = 9
    user32.ShowWindow.argtypes = [HWND, ctypes.c_int]
    user32.ShowWindow.restype = BOOL
    
    print("✓ Windows API functions defined successfully!")
    
except Exception as e:
    print(f"✗ Error defining Windows API functions: {e}")

# ============================================================================
# Helper functions
# ============================================================================

def get_window_title(hwnd):
    """Get window title from HWND"""
    length = user32.GetWindowTextLengthW(hwnd)
    if length > 0:
        buffer = ctypes.create_unicode_buffer(length + 1)
        user32.GetWindowTextW(hwnd, buffer, length + 1)
        return buffer.value
    return ""

def get_window_rect(hwnd):
    """Get window rectangle using GetWindowRect"""
    rect = RECT()
    if user32.GetWindowRect(hwnd, ctypes.byref(rect)):
        return (rect.left, rect.top, rect.right, rect.bottom)
    return None

def get_extended_frame_bounds(hwnd):
    """Get window rectangle using DwmGetWindowAttribute (more accurate for Vista+)"""
    try:
        rect = RECT()
        result = dwmapi.DwmGetWindowAttribute(
            hwnd,
            DWMWA_EXTENDED_FRAME_BOUNDS,
            ctypes.byref(rect),
            ctypes.sizeof(rect)
        )
        if result == 0:
            return (rect.left, rect.top, rect.right, rect.bottom)
    except Exception as e:
        print(f"    DwmGetWindowAttribute failed: {e}")
    return None

def get_process_id(hwnd):
    """Get process ID from window handle"""
    pid = DWORD()
    user32.GetWindowThreadProcessId(hwnd, ctypes.byref(pid))
    return pid.value

# ============================================================================
# Step 3: Find Feishu processes
# ============================================================================
print("\n" + "=" * 60)
print("Step 3: Finding Feishu processes")
print("=" * 60)

feishu_pids = set()
feishu_process_names = ['Feishu', 'Lark', '飞书']

try:
    print("\nListing all processes:")
    print("-" * 60)
    
    for proc in psutil.process_iter(['pid', 'name']):
        try:
            name = proc.info['name']
            pid = proc.info['pid']
            
            # Check if this is a Feishu process
            is_feishu = False
            for target in feishu_process_names:
                if target.lower() in name.lower():
                    is_feishu = True
                    break
            
            if is_feishu:
                feishu_pids.add(pid)
                print(f"  ✓ Feishu Process: PID={pid}, Name='{name}'")
            elif 'feishu' in name.lower() or 'lark' in name.lower():
                feishu_pids.add(pid)
                print(f"  ✓ Feishu Process (partial match): PID={pid}, Name='{name}'")
                
        except (psutil.NoSuchProcess, psutil.AccessDenied):
            pass
    
    print("-" * 60)
    if feishu_pids:
        print(f"\n✓ Found {len(feishu_pids)} Feishu process(es): {sorted(feishu_pids)}")
    else:
        print(f"\n✗ No Feishu processes found!")
        print(f"  Looking for process names containing: {feishu_process_names}")
        
except Exception as e:
    print(f"✗ Error finding Feishu processes: {e}")

# ============================================================================
# Step 4: Enumerate all windows and find Feishu windows
# ============================================================================
print("\n" + "=" * 60)
print("Step 4: Enumerating all windows and finding Feishu windows")
print("=" * 60)

feishu_windows = []
all_visible_windows = []

try:
    def enum_windows_callback(hwnd, lParam):
        """Callback for EnumWindows"""
        if user32.IsWindowVisible(hwnd):
            title = get_window_title(hwnd)
            pid = get_process_id(hwnd)
            
            window_info = {
                'hwnd': hwnd,
                'title': title,
                'pid': pid
            }
            
            # Check if this is a Feishu window (by process ID)
            if pid in feishu_pids:
                if title:  # Only add windows with titles
                    feishu_windows.append(window_info)
                    print(f"  ✓ Feishu Window: HWND={hwnd}, PID={pid}, Title='{title}'")
            
            # Also check by title (in case process ID matching fails)
            if title:
                all_visible_windows.append(window_info)
                # Check if title contains Feishu/Lark
                for target in feishu_process_names:
                    if target.lower() in title.lower():
                        if not any(w['hwnd'] == hwnd for w in feishu_windows):
                            feishu_windows.append(window_info)
                            print(f"  ✓ Feishu Window (by title): HWND={hwnd}, PID={pid}, Title='{title}'")
                        break
        
        return True
    
    # Convert callback to ctypes function pointer
    WNDENUMPROC = ctypes.WINFUNCTYPE(BOOL, HWND, LPARAM)
    callback = WNDENUMPROC(enum_windows_callback)
    
    print("\nEnumerating all visible windows...")
    print("-" * 60)
    user32.EnumWindows(callback, 0)
    print("-" * 60)
    
    print(f"\nTotal visible windows found: {len(all_visible_windows)}")
    
    if feishu_windows:
        print(f"\n✓ Found {len(feishu_windows)} Feishu window(s):")
        for i, win in enumerate(feishu_windows):
            print(f"  [{i}] HWND={win['hwnd']}, PID={win['pid']}, Title='{win['title']}'")
    else:
        print(f"\n✗ No Feishu windows found!")
        print(f"\nAll visible windows (showing first 20):")
        for i, win in enumerate(all_visible_windows[:20]):
            print(f"  [{i}] HWND={win['hwnd']}, PID={win['pid']}, Title='{win['title']}'")
        
except Exception as e:
    print(f"✗ Error enumerating windows: {e}")

# ============================================================================
# Step 5: Select main window and get its position
# ============================================================================
print("\n" + "=" * 60)
print("Step 5: Selecting main window and getting position")
print("=" * 60)

selected_window = None

if feishu_windows:
    # Prefer windows with non-empty titles
    titled_windows = [w for w in feishu_windows if w['title']]
    if titled_windows:
        selected_window = titled_windows[0]
        print(f"\n✓ Selected main window (with title):")
    else:
        selected_window = feishu_windows[0]
        print(f"\n✓ Selected first available window:")
    
    print(f"    HWND: {selected_window['hwnd']}")
    print(f"    PID: {selected_window['pid']}")
    print(f"    Title: '{selected_window['title']}'")
    
    hwnd = selected_window['hwnd']
    
    # Try to bring window to front
    print(f"\nTrying to bring window to front...")
    try:
        user32.ShowWindow(hwnd, SW_RESTORE)
        time.sleep(0.3)
        user32.SetForegroundWindow(hwnd)
        time.sleep(0.5)
        print("  ✓ Window should now be in front")
    except Exception as e:
        print(f"  ✗ Failed to bring window to front: {e}")
    
    # Get window rect using both methods
    print(f"\nGetting window position using multiple methods:")
    print("-" * 60)
    
    # Method 1: GetWindowRect
    rect1 = get_window_rect(hwnd)
    if rect1:
        left1, top1, right1, bottom1 = rect1
        width1 = right1 - left1
        height1 = bottom1 - top1
        print(f"  Method 1 (GetWindowRect):")
        print(f"    Left={left1}, Top={top1}, Right={right1}, Bottom={bottom1}")
        print(f"    Width={width1}, Height={height1}")
    else:
        print(f"  Method 1 (GetWindowRect): FAILED")
    
    # Method 2: DwmGetWindowAttribute (more accurate for Vista+)
    rect2 = get_extended_frame_bounds(hwnd)
    if rect2:
        left2, top2, right2, bottom2 = rect2
        width2 = right2 - left2
        height2 = bottom2 - top2
        print(f"  Method 2 (DwmGetWindowAttribute):")
        print(f"    Left={left2}, Top={top2}, Right={right2}, Bottom={bottom2}")
        print(f"    Width={width2}, Height={height2}")
    else:
        print(f"  Method 2 (DwmGetWindowAttribute): FAILED or not available")
    
    # Choose the best rect
    # Prefer DwmGetWindowAttribute if available and different from GetWindowRect
    if rect2 and (rect2 != rect1):
        print(f"\n✓ Using DwmGetWindowAttribute (more accurate)")
        final_rect = rect2
    elif rect1:
        print(f"\n✓ Using GetWindowRect")
        final_rect = rect1
    else:
        print(f"\n✗ Both methods failed!")
        final_rect = None
    
    if final_rect:
        left, top, right, bottom = final_rect
        width = right - left
        height = bottom - top
        
        selected_window['rect'] = final_rect
        selected_window['width'] = width
        selected_window['height'] = height
        
        print(f"\nFinal window position:")
        print(f"  Left={left}, Top={top}")
        print(f"  Right={right}, Bottom={bottom}")
        print(f"  Width={width}, Height={height}")
else:
    print(f"\n✗ No Feishu windows to select!")

# ============================================================================
# Step 6: Take screenshot
# ============================================================================
print("\n" + "=" * 60)
print("Step 6: Taking screenshot")
print("=" * 60)

screenshot = None

if selected_window and 'rect' in selected_window:
    left, top, right, bottom = selected_window['rect']
    width = selected_window['width']
    height = selected_window['height']
    
    print(f"\nTaking screenshot using multiple methods:")
    print("-" * 60)
    
    # Method 1: PIL ImageGrab
    print(f"\nMethod 1: PIL ImageGrab.grab()")
    try:
        bbox = (left, top, right, bottom)
        print(f"  Bounding box: {bbox}")
        
        screenshot = ImageGrab.grab(bbox=bbox)
        
        print(f"  ✓ Screenshot captured successfully!")
        print(f"    Size: {screenshot.size}")
        print(f"    Mode: {screenshot.mode}")
        
    except Exception as e:
        print(f"  ✗ ImageGrab failed: {e}")
        screenshot = None
    
    # Method 2: win32gui + BitBlt (for hidden windows)
    if screenshot is None:
        print(f"\nMethod 2: win32gui + BitBlt")
        try:
            import win32gui
            import win32ui
            import win32con
            
            # Get window DC
            hwndDC = win32gui.GetWindowDC(hwnd)
            mfcDC = win32ui.CreateDCFromHandle(hwndDC)
            saveDC = mfcDC.CreateCompatibleDC()
            
            # Create bitmap
            saveBitMap = win32ui.CreateBitmap()
            saveBitMap.CreateCompatibleBitmap(mfcDC, width, height)
            saveDC.SelectObject(saveBitMap)
            
            # BitBlt
            result = saveDC.BitBlt((0, 0), (width, height), mfcDC, (0, 0), win32con.SRCCOPY)
            
            # Convert to PIL image
            bmpinfo = saveBitMap.GetInfo()
            bmpstr = saveBitMap.GetBitmapBits(True)
            
            screenshot = Image.frombuffer(
                'RGB',
                (bmpinfo['bmWidth'], bmpinfo['bmHeight']),
                bmpstr, 'raw', 'BGRX', 0, 1
            )
            
            # Cleanup
            win32gui.DeleteObject(saveBitMap.GetHandle())
            saveDC.DeleteDC()
            mfcDC.DeleteDC()
            win32gui.ReleaseDC(hwnd, hwndDC)
            
            print(f"  ✓ Screenshot captured using win32gui!")
            print(f"    Size: {screenshot.size}")
            print(f"    Mode: {screenshot.mode}")
            
        except Exception as e:
            print(f"  ✗ win32gui method failed: {e}")
            screenshot = None
    
    # Save screenshot
    if screenshot:
        output_path = os.path.join(os.path.dirname(__file__), 'feishu_screenshot.png')
        try:
            screenshot.save(output_path)
            print(f"\n✓ Screenshot saved to: {output_path}")
        except Exception as e:
            print(f"\n✗ Failed to save screenshot: {e}")
    else:
        print(f"\n✗ All screenshot methods failed!")

# ============================================================================
# Step 7: Mark sidebar buttons
# ============================================================================
print("\n" + "=" * 60)
print("Step 7: Marking sidebar buttons")
print("=" * 60)

if screenshot and selected_window:
    print(f"\nAnalyzing window for sidebar button marking...")
    print(f"  Window size: {selected_window['width']} x {selected_window['height']}")
    
    # Based on Feishu screenshot analysis:
    # - Sidebar is on the left
    # - Sidebar width is about 14% of window width
    # - Button height is uniform (48 pixels)
    # - Top spacing: about 100 pixels (search box and avatar)
    # - Button spacing: about 4 pixels
    # - Button count: about 12 buttons
    
    sidebar_width_percent = 0.14
    button_height = 48
    top_spacing = 100
    button_spacing = 4
    button_count = 12
    
    # Calculate sidebar dimensions
    window_width = selected_window['width']
    window_height = selected_window['height']
    
    sidebar_width = int(window_width * sidebar_width_percent)
    button_width = sidebar_width - 10  # Some padding
    button_x = 5  # Small padding from left edge
    
    print(f"\nSidebar configuration:")
    print(f"  Sidebar width: {sidebar_width} pixels ({sidebar_width_percent*100}% of window)")
    print(f"  Button width: {button_width} pixels")
    print(f"  Button height: {button_height} pixels (UNIFORM)")
    print(f"  Top spacing: {top_spacing} pixels")
    print(f"  Button spacing: {button_spacing} pixels")
    print(f"  Button count: {button_count}")
    
    # Create drawing context
    draw = ImageDraw.Draw(screenshot)
    
    # Try to get a font
    try:
        font = ImageFont.truetype("arial.ttf", 12)
    except:
        try:
            font = ImageFont.truetype("C:/Windows/Fonts/arial.ttf", 12)
        except:
            font = None
    
    # Mark sidebar boundary (blue)
    print(f"\nMarking sidebar boundary (blue)...")
    draw.rectangle([0, 0, sidebar_width, window_height], outline='blue', width=2)
    
    # Mark buttons
    print(f"\nMarking sidebar buttons (red boxes and red dots)...")
    print("-" * 60)
    
    red_color = 'red'
    dot_size = 8
    
    for i in range(button_count):
        button_y = top_spacing + i * (button_height + button_spacing)
        
        # Only mark if button is within window
        if button_y + button_height <= window_height:
            # Draw red box
            box_rect = [button_x, button_y, button_x + button_width, button_y + button_height]
            draw.rectangle(box_rect, outline=red_color, width=2)
            
            # Draw red dot at center
            center_x = button_x + button_width // 2
            center_y = button_y + button_height // 2
            dot_rect = [
                center_x - dot_size // 2,
                center_y - dot_size // 2,
                center_x + dot_size // 2,
                center_y + dot_size // 2
            ]
            draw.ellipse(dot_rect, fill=red_color)
            
            # Draw button number
            if font:
                text_x = button_x + 5
                text_y = button_y + 5
                draw.text((text_x, text_y), str(i + 1), fill='white', font=font)
            
            print(f"  Button {i+1}: X={button_x}, Y={button_y}, Size={button_width}x{button_height}")
        else:
            print(f"  Button {i+1}: Skipped (outside window)")
    
    print("-" * 60)
    
    # Save marked screenshot
    marked_output_path = os.path.join(os.path.dirname(__file__), 'feishu_screenshot_marked.png')
    try:
        screenshot.save(marked_output_path)
        print(f"\n✓ Marked screenshot saved to: {marked_output_path}")
    except Exception as e:
        print(f"\n✗ Failed to save marked screenshot: {e}")

else:
    print(f"\n✗ No screenshot to mark!")

# ============================================================================
# Step 8: Final summary
# ============================================================================
print("\n" + "=" * 60)
print("Step 8: Final Summary")
print("=" * 60)

print(f"\n{'='*60}")
print("DEBUG SUMMARY")
print(f"{'='*60}")

print(f"\n1. Feishu Processes Found:")
if feishu_pids:
    for pid in sorted(feishu_pids):
        print(f"   ✓ PID: {pid}")
else:
    print(f"   ✗ None")

print(f"\n2. Feishu Windows Found:")
if feishu_windows:
    for i, win in enumerate(feishu_windows):
        print(f"   [{i}] HWND={win['hwnd']}, PID={win['pid']}, Title='{win['title']}'")
else:
    print(f"   ✗ None")

print(f"\n3. Selected Window:")
if selected_window:
    print(f"   ✓ HWND: {selected_window['hwnd']}")
    print(f"   ✓ PID: {selected_window['pid']}")
    print(f"   ✓ Title: '{selected_window['title']}'")
    if 'rect' in selected_window:
        left, top, right, bottom = selected_window['rect']
        print(f"   ✓ Position: Left={left}, Top={top}, Right={right}, Bottom={bottom}")
        print(f"   ✓ Size: {selected_window['width']}x{selected_window['height']}")
else:
    print(f"   ✗ None")

print(f"\n4. Screenshot:")
if screenshot:
    print(f"   ✓ Captured: Yes")
    print(f"   ✓ Size: {screenshot.size}")
    print(f"   ✓ Original saved: feishu_screenshot.png")
    print(f"   ✓ Marked saved: feishu_screenshot_marked.png")
else:
    print(f"   ✗ Not captured")

print(f"\n5. Sidebar Button Marking:")
if screenshot and selected_window:
    print(f"   ✓ Sidebar width: {sidebar_width} pixels")
    print(f"   ✓ Button height: {button_height} pixels (UNIFORM)")
    print(f"   ✓ Button count: {button_count}")
    print(f"   ✓ Buttons marked with: RED boxes and RED dots (click positions)")
else:
    print(f"   ✗ Not performed")

print(f"\n{'='*60}")
print("KEY FINDINGS")
print(f"{'='*60}")

print(f"""
1. Process Name: Feishu.exe (or Lark.exe)
   - Use psutil to find processes containing 'feishu' or 'lark'

2. Window Finding:
   - Use EnumWindows to enumerate all visible windows
   - Match by process ID (using GetWindowThreadProcessId)
   - OR match by window title (containing 'feishu' or 'lark')

3. Window Position:
   - Use DwmGetWindowAttribute (preferred for Vista+)
   - OR use GetWindowRect
   - DwmGetWindowAttribute includes extended frame bounds (more accurate)

4. Bring to Front:
   - ShowWindow(hwnd, SW_RESTORE) - restore if minimized
   - SetForegroundWindow(hwnd) - bring to front
   - Add small delays (0.3-0.5 seconds)

5. Screenshot:
   - Method 1: PIL ImageGrab.grab(bbox) - simple, but may have DPI issues
   - Method 2: win32gui + BitBlt - more reliable, works for hidden windows

6. Sidebar Button Marking (based on Feishu UI analysis):
   - Sidebar width: ~14% of window width
   - Button height: 48 pixels (UNIFORM for ALL buttons)
   - Button width: sidebar width - 10 pixels
   - Top spacing: ~100 pixels (search box + avatar)
   - Button spacing: ~4 pixels
   - Button count: ~12 buttons
   - Marking: RED boxes for boundaries, RED dots for click positions (center)
""")

print(f"\n{'='*60}")
print("SCRIPT COMPLETED")
print(f"{'='*60}")
