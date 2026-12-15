# Rail Rush 3D

A portrait-mode 3D endless runner built with Godot 4.

## Current gameplay

- Three connected railway lanes on a continuous running platform.
- Recycled track sections keep the railway extending as the player runs.
- Swipe left/right to change lanes and swipe up to jump.
- Keyboard controls for desktop testing.
- Random lane obstacles and lines of collectible gold coins.
- Score and coin counter, pause/resume, game-over screen and replay.
- Best score saved locally on the device.
- Lightweight procedural 3D graphics designed for mobile testing.

## Controls

| Action | Touchscreen | Keyboard |
| --- | --- | --- |
| Move left | Swipe left | Left Arrow / A |
| Move right | Swipe right | Right Arrow / D |
| Jump | Swipe up | Space / Up Arrow / W |
| Pause | Tap PAUSE | Tap the on-screen button |

## Open and run

1. Download the repository ZIP from GitHub and extract it.
2. Open Godot 4.
3. Import the extracted folder containing `project.godot`.
4. Open the project and press Play.

The main scene is `res://scenes/Main.tscn`.

## Android testing

The project is configured for portrait mobile play and uses touchscreen swipe input. Test it in Godot on the Android device before preparing any release build. Android export templates and signing are not part of this project stage.

## Project status

This is an actively developed game project. The source code and automated checks do not replace real gameplay testing on the target phone. Please report any runtime errors or unexpected behaviour so they can be corrected.
