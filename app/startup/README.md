# Startup artwork

Blackclaw displays one image at a time, with its credit overlaid at the bottom.
Phones start with individually framed 9:19.5 crops. Wide windows use 19.5:9
crops. Each image fills the viewport and trims to the screen's actual
proportions. Several sources supply two
different views, such as the spires and waterfalls of the same floating islands
or the basin and citadel in the same DC Universe Online scene.

Each launch shuffles the slideshow. A long load plays through the shuffled
artwork before reshuffling, with no immediate repeat. A fast load shows two
scenes for three seconds each before handing off to the Census browser.

[The asset manifest](landscapes.json) records the credit and exact publisher
image URL for each slide. The source galleries are maintained by Daybreak for
[EverQuest II](https://www.daybreakgames.com/press/eq2/screenshots),
[PlanetSide 2](https://www.daybreakgames.com/press/ps2/screenshots),
[DC Universe Online](https://www.daybreakgames.com/press/dcuo/screenshots), and
[Magic Online](https://www.daybreakgames.com/press/mtgo/artwork).

Blackclaw’s six original illustrations were made with OpenAI’s built-in image
generator. The prompts requested wide, digitally painted establishing shots
with distant subjects and no characters, logos, or lettering. The scenes were
an alpine citadel and river, floating basalt islands and waterfalls, moorland
ruins, a desert waystation, an ice frontier, and a moonlit fjord.

Native builds read the manifest and artwork from the exported project. The web
export writes the crops to `startup-art/` next to `index.html`. The shell loads
individual images while the engine downloads.

After importing the project, run
`godot --headless --path app --script res://tests/startup_artwork.gd` to check
both crops, attribution and two full shuffle cycles.
