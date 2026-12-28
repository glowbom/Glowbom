# Solo Founder art notes

## Offices and travel

The studio and agent office use original geometry, materials and animations built for Solo Founder. The game includes no Office Story models, characters, textures or animations.

- [Encounter scenes](encounter_space.gd) reuse the original office and café. The [podcast, dinner and hackathon](encounter_stage.gd) use procedural stages, animated guests and props from the player's pack. The audience is a representative group. The simulation counts attendance separately.
- [Headquarters](hq_floor.gd) uses custom geometry for the feature wall, lighting, lounge and planters. The [logo editor](hq_logo.gd) renders player strokes, an imported image or a monogram made with Barlow.
- The [jet](flight_space.gd) uses an original procedural mesh, [paint](art/flight_paint.gdshader) and [sunset sky](art/flight_sky.gdshader). The [flight map](flight_map.gd) uses the company's hand-drawn atlas with a route centered on the two destinations.
- [apartment.gd](apartment.gd), [desk.gd](desk.gd) and [founder.gd](founder.gd) build the high-rise studio, workstation and seated founder. The desk textures live in [props](props/).
- [agent_office.gd](agent_office.gd) arranges the three teams in a shared loft built by [team_room.gd](team_room.gd). [studio.gd](studio.gd) renders the office onto the founder's monitor. Opening the monitor gives the player direct control of its camera.
- [teammate.gd](teammate.gd) builds and animates figures with hair and clothing inspired by the portraits. [team_desk.gd](team_desk.gd) builds their workstations. Each vacant screen shows a crop of the skyline. Assigning a job changes the screen and typing motion.
- During meetings, the office camera moves in as teammates stand and walk around their desks. Visitors from another office enter through the foreground. [meeting_view.gd](meeting_view.gd) places a name and portrait above each speaker and shows dialogue from the project they discussed.
- The city beyond the glass uses a still panorama. [Day sky](art/day_sky.gdshader) adjusts the studio view through the day, and [Team sky](art/team_sky.gdshader) projects the same artwork in the agent offices. The playable spaces end at the windows.

## Opening narration

The 16 [spoken introductions](narration/) use a synthetic narrator generated with OpenAI Sound. The scripts are the original opening lines in [campaigns.json](custom/campaigns.json). The game loads one 24 kHz mono MP3 per opening. Each line is also captioned and can be muted or skipped. A custom line plays silently.

## Editable models

The [starter library](custom/models/) contains original geometry for Solo Founder. [Model Kit](model_kit.gd) assembles solids, triangle meshes and materials in Godot. [The character rig](avatar_rig.gd) attaches each part to an animated joint. The two woman models share their faces, clothing and limbs. Look for the `hair` group to compare the bun and bob. [Studio Makeover](examples/makeover/) pairs the bob with a brass-trimmed swivel chair.

The [pack guide](docs/packs.md) covers changing characters, furniture, meals and decor. Pack portraits and 3D models are independent. Camera targets and animation paths stay fixed.

## Teammate portraits

[global_candidates.png](art/global_candidates.png) contains 24 fictional employees. Each row supplies four local candidates, in order from New York through London, Stockholm, Tokyo, Singapore and Sydney. The five colors and rig in each `office.regional_staff` entry carry that character's look into the 3D office, calls and gatherings.

<details>
<summary>Portrait sheet prompt for the built-in OpenAI image generator</summary>

Create a single 2:3 portrait orientation contact sheet, absolutely precise regular grid of 4 columns and 6 rows of square photographs. 24 distinct realistic fictional adult startup employees. Each full-bleed square must contain exactly one centered, approachable employee, photographed from shoulders up, full head visible, eyes at mid-height. Line up eyes consistently. Each cell fills 25% width, 16.67% height of page edge to edge, with NO margins, gutters, borders, labels, logos or lettering anywhere. Every photo has its own muted, softly out-of-focus modern office background. Cinematic editorial photography, natural skin textures, daylight, medium contrast, friendly confident expressions looking directly at camera. Different faces, ages from 26 to 55. Each row follows the same gender order of woman, man, woman, man. Distinct styling in each square.

Row 1 New York: black woman with curly shoulder-length hair in blue top; dark-haired man with close beard in navy shirt; woman with long brown waves in coral top; East Asian American man in grey jacket.

Row 2 London: South Asian British woman in plum top; older man with silver hair and dark jacket; Black British woman with natural curls in green top; bearded man with red hair in blue.

Row 3 Stockholm: woman with short blonde hair wearing burgundy; man with short brown hair smiling in green shirt; brown woman with black wavy hair in yellow; mature man with dark blond hair and glasses in navy.

Row 4 Tokyo: Japanese woman with straight black hair in blue; Japanese man with swept black hair in slate grey; Japanese woman with dark brown bob in ochre; middle-aged Japanese man with grey temples in teal.

Row 5 Singapore: woman with dark hair and brown skin in teal; East Asian man with glasses in pale blue; woman with long black waves in violet; tan Southeast Asian man with trimmed beard in burnt orange.

Row 6 Sydney: white woman with chestnut hair in green; Polynesian man with dark curly hair in muted red; East Asian woman with mid-length dark hair in blue; man with wavy sandy hair and light stubble in brown jacket.

Ensure 24 separate photos, 4 columns across, 6 rows down, no text.

</details>

The eight additional fictional teammates in [regional_candidates.png](art/regional_candidates.png) were generated for this game with OpenAI image generation. The top row supplies the default portraits for Drama and the bottom row supplies Balneário Camboriú. [The atlas](office_map.gd) uses original schematic coastlines. The rooftop, beach, palm trees and sky use [procedural scenery](gathering_space.gd) and an [island shader](art/island_sky.gdshader).

The four human candidates in [candidates.png](art/candidates.png) are fictional. Their portraits were generated for Solo Founder with OpenAI image generation. [Candidate portraits](candidate_portraits.gd) reads the sheet in row order for Mara, Theo, Nia and Eli. Each face gets a separate texture so the circular crop stays centered. A candidate's `portrait` in [workplace.json](custom/workplace.json) can supply a replacement picture. An empty path uses the photo for that candidate's `look`.

[portraits](portraits/) contains the twelve original PNGs supplied for the game in `Family-Office-AI-Portraits.zip`. [team.gd](team.gd) maps them to the roster by name. Godot limits imported textures to 320 pixels for distribution and [avatar.gdshader](art/avatar.gdshader) draws the circular crop at runtime. To change a portrait, replace its PNG with a square image of the same name and reimport the project.

The supplied archive contained no separate license file. Check redistribution rights for the portraits and screenshots containing them before a public release.

The Athens Founders pack uses a separate [portrait of Iris Vella](examples/athens/images/iris.png), a fictional producer created with OpenAI image generation.

## Startup selection and sketchbook

[opening.gd](opening.gd) places eight cinematic frames above the startup pitches. The opening story uses white text on black and advances at the player's pace. [brainstorm.gd](brainstorm.gd) uses Pulse's portrait alongside feedback on the player's pitch.

[sketch_pad.gd](sketch_pad.gd) records freehand strokes on a 320 × 480 portrait page. Each stroke stores alternating x and y coordinates measured from the upper left, with y increasing downward. [design.gd](design.gd) recognizes the controls and checks their placement. [sketch_phone.gd](sketch_phone.gd) uses those same coordinates to draw each phone interface and respond to taps.

The apps draw their controls locally. [venture_phone.gd](venture_phone.gd) animates invitations, routes, draft replies, satellite scans, robots and highlight selections. [prototype.gd](prototype.gd) draws four pastries, a shopping bag and a heart for favorites. [flashcards.gd](flashcards.gd) pairs 18 Spanish words with pictures across three lessons and draws a paper rocket above a ringed planet.

[Anton](https://github.com/google/fonts/tree/main/ofl/anton) and [Barlow](https://github.com/google/fonts/tree/main/ofl/barlow) are bundled with their SIL Open Font Licenses in [fonts](fonts/).

## San Francisco panorama

The built-in OpenAI image generation tool generated the panorama from this prompt.

> Use case: photorealistic-natural, environment texture for a AAA 3D game's original urban cinematic. Make a very wide, ultra-real, richly detailed, 2.45:1 panoramic photograph overlooking San Francisco downtown from a 26th floor SOMA high rise, looking out across the Bay at sundown. This is JUST the unobstructed exterior view. A dense, sophisticated California cityscape with hundreds of windows twinkling to life, strongly contrasting sunset at the end of golden hour. Frame the horizon at 41 percent of image height. Dramatic 35mm lens wide horizontal framing. The LEFT HALF looks over the modern San Francisco skyline with the Transamerica pyramid, high rise glass and concrete towers in deep petrol blue catching golden reflections, with interesting distinct vertical shapes, lit offices, a few red warning lights. The RIGHT HALF shows the shimmering bay and the beautiful steel suspension towers of the San Francisco Bay Bridge, its traffic and tiny rows of existing lights clearly visible, stretching from bottom center into the distance toward the warm peach and dusty coral layered hills of Oakland, bridge towers near 66 and 79% of frame. Street lights below, glimmers of car headlights in the bottom foreground. Sky streaked with gorgeous long wisps of lavender, warm pink, apricot and deep blue layers of clouds, glowing golden sunlight through haze at horizon toward center right. Warm sky and city light contrasts with deep rich blue shadows of urban evening. Authentic and extremely crisp high-budget cinematic photography, subtle filmic color grade, no illustration, no stylization, no CGI-look. Full bleed landscape only, absolutely no window frame, no interior, no human, no text, no graphic design, no overlays, no logos, no watermarks or borders.

## Regional panoramas

[Atlantic](art/atlantic.png) and [Pacific](art/pacific.png) are original illustrated views generated for Solo Founder with OpenAI image generation. Each combines three city panoramas. Atlantic covers New York, London and Stockholm. Pacific covers Tokyo, Singapore and Sydney. [ScenePack](scene_pack.gd) extracts the current skyline and shares it across rooms and video calls. The views are artistic interpretations of each city.

The built-in OpenAI image generation tool created both panoramas from the prompts below. Each offers an imagined view of the city. Personal loft footage and the reference screenshot stay outside the built-in assets. [Location templates](custom/locations.json) and [the ZIP guide](custom/LOCATIONS.txt) cover each city's framing, photo and lunch settings.

### [Drama, Greece](art/drama.png)

The artwork draws on Mount Falakro and the ponds of Agia Varvara Park. [Visit Greece on Drama](https://www.visitgreece.gr/en/mainland/macedonia/drama) and [Agia Varvara Park](https://www.visitgreece.gr/en/routes/drama-the-modern-winemaking-miracle).

> Use case photorealistic-natural. A single ultra-wide original full-bleed 2.45:1 cinematic panoramic photograph of Drama, the small inland city in northern Greece, from the roof of an apartment at the edge of the town, looking across Agia Varvara Park towards the slopes of Mount Falakro. Distinctive rolling blue-violet mountain ridges across the width of the entire picture with wisps of mist in the folds. The ridgeline is 37% down from top, above it a glorious golden-hour sky with violet to copper clouds in the evening glow. The view below is a patchwork of real-world low-rise northern Greek town architecture, mid-century white and pale ochre apartment buildings with balcony railings and awnings, reddish terracotta tiled roofs, trees, golden light on parapets, the first small warm lights in hundreds of windows. In the middle foreground on the right is a long restored historic stone tobacco warehouse, terracotta roof and many warm lit windows beside enchanting Agia Varvara spring ponds with dark emerald water, plane trees and a little wooden footbridge. Wide view, not a closeup. Warm reflections of lamps twinkle on the water. Rich natural contrast, subtle filmic color, exquisite clarity and detail, realistic modern editorial landscape photography. Place the focal points near 65% of image width. Full-bleed unobstructed exterior only. No interior, rail in foreground, window frame, balcony in foreground, sea, island, coastline, big skyscrapers, Santorini, humans up close, text, graphic design, watermark, borders, logos, illustration or stylization.

### [Balneário Camboriú, Brazil](art/camboriu.png)

The composition takes inspiration from the player's reference of the beach and the [observation wheel](https://ingressos.rodafg.com.br/).

> Use case photorealistic-natural. A single original full-bleed game panorama in ultra-wide 2.45:1 aspect ratio. Imagine the uninterrupted outdoor view from a high-rise on the hillside at the northern end of Praia Central in Balneário Camboriú, Santa Catarina, Brazil, looking south across the bay in cinematic early evening. Natural high-end architectural and landscape photography. Straight, level ocean horizon 42% down. The left half is luminous turquoise and deep teal Atlantic water with ripple bands and a small forested island. Behind it, the dense city wraps around the coast. The right half features the sweeping crescent of pale golden sand descending from distant headland to lower right with fine white breaking surf, a lit promenade and a dramatic skyline of many very tall slim modern glass and white concrete apartment towers. The focal point, in the near foreground at 68% of frame width, is a prominent white steel Ferris observation wheel with fine radial spokes, neatly spaced dark glass enclosed gondolas and white illuminated rim, standing on its supports on the green leafy seaside promontory, a curved stone jetty leading out beside it. The entire wheel must be visible, three-quarter angle, covering 49% of image height with its hub at 63% of image height and its feet below. Humid hazy green coastal mountains recede in the distance behind the city lights. Peach and lavender sunset clouds, warm gold reflections and clear highlights in hundreds of twinkling windows. Rich natural contrast, exquisite crisp detail, authentic place. Single full-bleed exterior view only. No interior, window frame, balcony, text, graphic design, watermark, border, logo, lettering, advertisement, recognizable face, illustration or stylization.

## Startup artwork

The built-in OpenAI image generation tool made three texture atlases. Each frame of [ventures.png](art/ventures.png), [social.png](art/social.png) or [startups.png](art/startups.png) fills the image area of a startup choice. Godot crops them at runtime. The labels and check marks are game controls.

### One-tap plans and Shared rides

> Use case: photorealistic-natural. Asset type: one cinematic game texture atlas, exactly two equally sized landscape movie stills stacked vertically without any border or gutter, hard cut at exactly y=50%. Whole canvas is square so each scene is twice as wide as tall. Rich cinematic contrast, subtle film grain, vivid colors, original realistic editorial photographs with energy and motion. Center the subject in each panel and leave the top left quiet and dark. TOP HALF: A crew of four diverse stylish college-age adult friends meeting up to play basketball on an outdoor San Francisco hilltop basketball court at a flaming peach sunset, city skyline visible, laughing in candid conversation, one in a red tee with a basketball under his arm, a raised hand about to high-five in the center. Medium wide view. BOTTOM HALF: A sleek electric car at the curb at night in San Francisco lit by reflections of vibrant turquoise and violet neon concert venue lights, adult concertgoers in silhouette getting into the car, cinematic taillights, a crowd in the distance, wet asphalt, bustling atmosphere. No signage, no text, no letters, no logos, no brands, no watermarks or graphics.

### Other six markets

> Use case: photorealistic-natural. Asset type: ONE texture atlas for a cinematic startup game, to be sliced in engine into exactly 6 ultrawide landscape frames. The entire sheet is landscape 3:2. A perfectly regular 2 COLUMN x 3 ROW GRID, touching edge to edge at x=50%, y=33.33% and 66.67%. Each cell is a separate very wide (2.25:1) edge-to-edge movie still with a bold centered silhouette. No borders, no gutters, no text, no visible words or logos, no UI, no framing. All six share rich anamorphic contrast, soft atmospheric lighting, film texture, photographic realism and vivid colors, but each a distinct palette. Center the subject in each cell and keep top left uncluttered and dark. Read across:
> Top left: intimate over-the-shoulder of a solo streetwear shop owner at night, sleek open laptop in focus showing a glowing green stylized pile of chat bubbles, surrounded by stacks of small shipping boxes and colorful sneakers, teal and amber rim lighting.
> Top right: breathtaking silver satellite with gold foil body, solar wings outstretched diagonally in orbit above a curved blue Earth with glowing orange forest fires visible below and sunrise on horizon. Deep indigo sky.
> Middle left: dramatic low angle shot of a small sleek orange autonomous wheeled warehouse delivery robot with twin glowing white headlights carrying a cardboard parcel, rushing toward camera through a long aisle, blue industrial light, orange shelves, motion blur.
> Middle right: profile of an energized young adult woman streamer in large illuminated headphones leaning in towards a broadcast microphone, violet and pink neon against midnight blue, monitors out of focus.
> Bottom left: delicious flaky golden croissants piled on a tray at a busy bakery in the early morning sun, closeup, honey gold light rays.
> Bottom right: sunny Barcelona skyline, distinctive cathedral spires rising among terracotta rooftops and palm trees by the Mediterranean sea, pastel turquoise-blue sky streaked with warm peach clouds, travel photography.
> Keep the clean 2-by-3 grid, all six panels equal in size.

## Tokyo panorama

The [skyline for Tokyo After Hours](examples/tokyo/images/tokyo.png) was created with built-in imagegen for this example pack. It appears in the window and on the ride startup card. The base game keeps its original skyline.

### Prompt

> Photorealistic, original cinematic 2.45:1 ultrawide panorama of Tokyo at blue hour, a high-rise view looking across the dense city from a 26th floor. An illuminated red and white Tokyo Tower stands just right of center at x=60%, top around y=19%. A distant snow-capped Mount Fuji to the left of it, subtle, beyond layers of purple foothills on the horizon at y=44%. Lavender clouds and luminous peach twilight bleeding into deep indigo overhead. The whole lower half is dreams of city life, detailed midrise rooftops, elevated railways and tiny amber and white lights, sharply focused, realistic weather, dramatic atmospheric depth. An unobstructed exterior background texture for a 3D game. Level horizon, full bleed. No interior, people, furniture, balcony, window, glass reflection, foreground frame, UI, text, logos or signs.

## Syros panorama

Built-in imagegen produced the [Aegean Studio window view](examples/greece/images/syros.png). This is an imagined view inspired by the port, with no claim of geographic accuracy.

### Prompt

> Original photographic cinematic ultra-wide background panorama of Ermoupoli harbour on Syros island in the Greek Cyclades, 2.45:1 landscape image, a sunlit high hillside view over the sparkling Aegean sea and a sweeping horseshoe harbor in the late golden afternoon. The sea horizon is level at 43% down the frame. Far low mountainous islands float behind a small white ferry in luminous blue water. The middle and right of this frame have a clear legible view of pastel apricot, whitewashed and ochre neoclassical houses cascading down the steep Greek hill with terracotta tile roofs and a light stone church with a small blue dome. A curving stone quay, tiny white sailboats, brilliant shafts of sunlight reflected off the sea, airy pale blue sky with just a few thin peach clouds, warm detailed shadows, delicate atmospheric depth. Realistic wide angle view from high above the port. Full bleed exterior vista, empty foreground, no balconies, windows, railings, walls enclosing the shot, people, interior objects, text, letters, captions or logos. An original distant landscape for a cinematic 3D game window.
