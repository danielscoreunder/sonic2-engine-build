#!/usr/bin/env python3
"""Make the main menu's Achievements button open the engine's own Achievements screen.

The stock RSDKv4 decomp sends that button to the phone's Game Center and, because there is none on the web,
shows the "Unable to Connect" dialog. The engine already ships an Achievements screen (AchievementsMenu,
compiled when RETRO_USE_ORIGINAL_CODE is 0); this just opens it the same way the Options button opens its menu.

usage: patch_achievements.py <path to RSDKv4-Decompilation checkout>
"""
import re, sys, pathlib

path = pathlib.Path(sys.argv[1]) / "RSDKv4" / "NativeObjects" / "MenuControl.cpp"
raw = path.read_bytes().decode("utf-8")
crlf = "\r\n" in raw
src = raw.replace("\r\n", "\n")

if "AchievementsMenu" in src:
    print("MenuControl.cpp already opens AchievementsMenu, nothing to do")
    sys.exit(0)

m = re.search(r"(?P<indent>[ \t]*)case BUTTON_ACHIEVEMENTS:\n(?P<body>.*?)\n(?P=indent)[ \t]{4}break;\n", src, re.S)
if not m:
    sys.exit("patch_achievements.py: could not find 'case BUTTON_ACHIEVEMENTS:' in MenuControl.cpp (engine source changed?)")

ind = m.group("indent")
body = m.group("body")
new = (
    f"{ind}case BUTTON_ACHIEVEMENTS:\n"
    f"#if !RETRO_USE_ORIGINAL_CODE\n"
    f"{ind}    // web port: there is no platform achievements service, so open the engine's own Achievements screen\n"
    f"{ind}    self->state                  = MENUCONTROL_STATE_ENTERSUBMENU;\n"
    f"{ind}    self->autoButtonMoveVelocity = 0.0;\n"
    f"{ind}    button->g                    = 0xFF;\n"
    f"{ind}    button->labelPtr->state      = TEXTLABEL_STATE_NONE;\n"
    f"{ind}    self->backButton->visible    = true;\n"
    f"{ind}    CREATE_ENTITY(AchievementsMenu);\n"
    f"#else\n"
    f"{body}\n"
    f"#endif\n"
    f"{ind}    break;\n"
)
out = src[: m.start()] + new + src[m.end():]
if crlf:
    out = out.replace("\n", "\r\n")
path.write_bytes(out.encode("utf-8"))
print("patched", path)
