TURTLE CONTROL CENTER - PIXELBOX LITE EDITION
============================================

WHAT'S NEW
----------
- PixelBox Lite now draws the dashboard backdrop using a 2x3 pixel canvas.
- Deep blue/purple ambient graphics, a subtle signal pattern and a small
  pixel-art mining turtle give the interface more depth.
- The existing English text interface, menu actions and keyboard controls
  remain in place and readable above the pixel layer.
- PixelBox automatically resizes when the terminal or monitor dimensions change.
- If PixelBox cannot be loaded, the controller falls back to the original
  text-only drawing mode instead of stopping the program.

FILES
-----
control.lua          Controller program. Install on the computer.
turtle.lua           Mining agent. Install on each mining turtle.
pixelbox_lite.lua    PixelBox Lite library. Keep beside control.lua.
LICENSE-PixelBox-Lite  MIT license for the bundled PixelBox Lite library.

INSTALLATION
------------
CONTROLLER COMPUTER:
1. Copy control.lua and pixelbox_lite.lua into the same folder (normally the
   computer's root directory).
2. Attach a wireless modem and make sure it is enabled.
3. Run: control

MINING TURTLE:
1. Copy turtle.lua onto each turtle.
2. Attach a wireless modem upgrade and a pickaxe upgrade.
3. Make sure fuel is available in the turtle inventory.
4. Run: turtle

Do not put pixelbox_lite.lua on the mining turtle. PixelBox is only used by
this controller's display.

CONTROLS
--------
- Main menu: press 1-9 to choose an option; Q exits.
- Device List: enter the turtle ID; N/P changes pages; Q goes back.
- Live Monitor: N/P changes pages; Q goes back; data refreshes every second.
- Help & Setup: N goes to the next page, P goes back, Q closes the guide.
- Confirmation screens: enter Y to confirm or N to cancel.

AUTO MINING
-----------
1. Place a chest, barrel or shulker box at the turtle's home position.
2. Place the turtle directly in front of it, facing away from the container.
3. In the controller choose Auto Mining, select the turtle, enter a distance,
   choose a mining mode and confirm.
4. The turtle returns to the home container when its inventory fills or the
   requested distance is complete, unloads what it can, and resumes the route
   when possible.

PixelBox is a display enhancement only. It does not change the TURTLE_OS radio
protocol or the turtle's mining logic. Keep the controller and turtle programs
from this same release together for best compatibility.

NOTES
-----
- Requires CC:Tweaked with a color terminal/monitor that supports blit.
- The controller and mining turtle must be on the same wireless rednet network.
- This package was syntax-checked and exercised in a Lua mock of the CC:Tweaked
  terminal, including PixelBox initialization, drawing, resize and fallback.
- A real Minecraft world/device test has not been performed in this session.

PixelBox Lite is bundled in minified form from the user-provided library archive.
See LICENSE-PixelBox-Lite for its MIT license and copyright notice.
