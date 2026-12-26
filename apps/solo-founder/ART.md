# Solo Founder art notes

## Two 3D rooms

The studio and agent office use original geometry, materials and animations built for Solo Founder. The game includes no Office Story models, characters, textures or animations.

- [apartment.gd](apartment.gd), [desk.gd](desk.gd) and [founder.gd](founder.gd) build the high-rise studio, workstation and seated founder. The desk textures live in [props](props/).
- [agent_office.gd](agent_office.gd) builds the miniature office, desks and three animated robots. [studio.gd](studio.gd) renders this second room onto the founder's monitor and opens it for direct interaction.
- The city beyond the glass is a still [panorama](art/bay.png) projected by [horizon.gdshader](art/horizon.gdshader). The playable spaces end at the windows.

## Sketchbook

[sketch_pad.gd](sketch_pad.gd) records freehand strokes on a 320 × 480 portrait page. Each stroke stores alternating x and y coordinates measured from the upper left, with y increasing downward. [design.gd](design.gd) recognizes the controls and checks their placement. [prototype.gd](prototype.gd) draws the interactive phone layout in those same coordinates, using original SVG pastry illustrations embedded in the script.

[Anton](https://github.com/google/fonts/tree/main/ofl/anton) and [Barlow](https://github.com/google/fonts/tree/main/ofl/barlow) are bundled with their SIL Open Font Licenses in [fonts](fonts/).

## Panorama

The built-in OpenAI image generation tool generated the panorama from this prompt.

> Use case: photorealistic-natural, environment texture for a AAA 3D game's original urban cinematic. Make a very wide, ultra-real, richly detailed, 2.45:1 panoramic photograph overlooking San Francisco downtown from a 26th floor SOMA high rise, looking out across the Bay at sundown. This is JUST the unobstructed exterior view. A dense, sophisticated California cityscape with hundreds of windows twinkling to life, strongly contrasting sunset at the end of golden hour. Frame the horizon at 41 percent of image height. Dramatic 35mm lens wide horizontal framing. The LEFT HALF looks over the modern San Francisco skyline with the Transamerica pyramid, high rise glass and concrete towers in deep petrol blue catching golden reflections, with interesting distinct vertical shapes, lit offices, a few red warning lights. The RIGHT HALF shows the shimmering bay and the beautiful steel suspension towers of the San Francisco Bay Bridge, its traffic and tiny rows of existing lights clearly visible, stretching from bottom center into the distance toward the warm peach and dusty coral layered hills of Oakland, bridge towers near 66 and 79% of frame. Street lights below, glimmers of car headlights in the bottom foreground. Sky streaked with gorgeous long wisps of lavender, warm pink, apricot and deep blue layers of clouds, glowing golden sunlight through haze at horizon toward center right. Warm sky and city light contrasts with deep rich blue shadows of urban evening. Authentic and extremely crisp high-budget cinematic photography, subtle filmic color grade, no illustration, no stylization, no CGI-look. Full bleed landscape only, absolutely no window frame, no interior, no human, no text, no graphic design, no overlays, no logos, no watermarks or borders.
