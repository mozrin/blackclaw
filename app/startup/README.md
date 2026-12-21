# Startup artwork

The Web shell starts the slideshow before the engine downloads. Native builds
start it before loading the Census browser scene. The artwork advances after
three seconds of full visibility, with two scenes shown on a fast launch.
Slower starts continue through all four.

The images are optimized versions of the approved
[game gallery artwork](../browser/game_gallery/README.md) and Blackclaw's
[logo](../../assets/logo.png). Native builds use the logo while the first
artwork loads. EverQuest II and PlanetSide 2 use Daybreak’s
official screenshots. The DC Universe Online and Magic Online scenes use the
same original genre illustrations as the chooser. The Blackclaw logo has its
own strip below the artwork so it stays clear of the illustration.

`app/tools/prepare.py` embeds these resources and the localized startup labels
into the Web export template. The native scene reads the same artwork locally.
