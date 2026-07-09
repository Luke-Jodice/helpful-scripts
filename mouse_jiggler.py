#!/usr/bin/env python3
"""
mouse_jiggler.py — keep your computer awake by nudging the mouse periodically.

Requires pyautogui:
    pip install pyautogui

Run:
    python mouse_jiggler.py                 # default: jiggle every 30s
    python mouse_jiggler.py --interval 60   # jiggle every 60s
    python mouse_jiggler.py --distance 5    # move 5px instead of 3px
    python mouse_jiggler.py --random        # randomize timing/movement a bit

Stop with Ctrl+C.
"""

import argparse
import random
import sys
import time

try:
    import pyautogui
except ImportError:
    sys.exit("pyautogui is not installed. Run: pip install pyautogui")

# The default fail-safe stops the program if the cursor hits a screen corner.
# Tiny jiggles won't normally trigger it, but disable it if you'd rather it
# never interrupt the jiggler. Leaving it on is the safer choice.
pyautogui.FAILSAFE = True


def jiggle(distance: int) -> None:
    """Nudge the cursor and return it to (about) where it started."""
    x, y = pyautogui.position()
    pyautogui.moveTo(x + distance, y, duration=0.2)
    pyautogui.moveTo(x, y, duration=0.2)


def main() -> None:
    parser = argparse.ArgumentParser(description="Jiggle the mouse to stay active.")
    parser.add_argument("--interval", type=float, default=30,
                        help="Seconds between jiggles (default: 30)")
    parser.add_argument("--distance", type=int, default=3,
                        help="Pixels to move (default: 3)")
    parser.add_argument("--random", action="store_true",
                        help="Add small random variation to timing and movement")
    args = parser.parse_args()

    print(f"Jiggling every ~{args.interval:g}s. Press Ctrl+C to stop.")
    try:
        while True:
            distance = args.distance
            wait = args.interval
            if args.random:
                distance = max(1, args.distance + random.randint(-2, 2))
                wait = args.interval * random.uniform(0.7, 1.3)
            jiggle(distance)
            time.sleep(wait)
    except KeyboardInterrupt:
        print("\nStopped.")


if __name__ == "__main__":
    main()
