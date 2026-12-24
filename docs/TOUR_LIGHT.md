# City gardens and bridge lights

[Play World Tour](https://michael-baker-us.github.io/gridlock/?v=1.47.0) · [Measurements for 32 views](review/light/highlights.csv) · [Release checks](ROADMAP.md)

The first review turned bridges into playable streets. In the next set of phone captures, many roofs still looked identical from above. A warehouse could pass for an apartment tower. The bay in San Francisco was almost one shade from bank to bank, and the Golden Gate faded into the water at night. In Banff, evenly spaced stacks of green disks drew more attention than the mountain.

I used three questions to guide the revision. Can you recognize the place before you read its name? Can you trace a car through the frame? Does the view still work in rain after dark? The last two need a check on a phone outdoors.

## San Francisco · Stop 11

[San Francisco Travel’s description of Lombard Street](https://www.sftravel.com/things-to-do/attractions/iconic-sf/lombard-street) singles out the hydrangeas along the bends. In the game, each bed follows the slope of the same path the driver follows. The wall ends before the crossing, leaving the stripes and the next waiting car visible.

| 1.46 | 1.47 |
| --- | --- |
| ![The descent above open ground and a flat blue channel](review/light/bay-old.png) | ![Flowers and retaining walls along the descent, with a deeper blue channel](review/light/bay-new.png) |
| ![The dark deck in night rain](review/light/bridge-old.png) | ![Warm light on the towers, the deck and the water](review/light/bridge-new.png) |

## Sydney · Stop 55

The fixed bridge now crosses a channel with a deeper center, a shallow shelf, broken foam and short reflections. All nine fixed spans use their actual bank coordinates. The harbor mouth in Sydney opens between two corners. In Panama the separate lift crossing keeps its existing waterway.

Look below the bridge. The previous row of equal-sized roof caps became shops with upper floors set back above planted terraces. Small squares open the view through the blocks. The building positions and the camera are the same in both captures.

| 1.46 | 1.47 |
| --- | --- |
| ![Repeated flat roof caps at Circular Quay](review/light/sydney-old.png) | ![Stepped offices and gardens leading to a shaded channel](review/light/sydney-new.png) |

## Barcelona · Stop 1

The [city’s guide to Eixample gardens](https://bcnroc.ajuntament.barcelona.cat/jspui/bitstream/11703/129581/5/jardins-eixample-eng_paginaxpagina.pdf) describes gardens inside the blocks. At this scale the roofs hid much of that life. Stepping down sections of the perimeter exposes the crowns in the center. Smaller houses at the edges now wrap around courtyards, retaining the wall they share with their neighbors.

| 1.46 | 1.47 |
| --- | --- |
| ![Flat ring roofs and uniform lanes of houses](review/light/barcelona-old.png) | ![Trees visible in the courts and planted lanes below the arch](review/light/barcelona-new.png) |

## Tokyo · Stop 3

The first tower study lost too much of the color around Shibuya. In the revision, signs made of simple illuminated shapes hang from the upper floors. The station forecourt and the crossing stay open. Windows light up in groups at night and the glass picks up more sky on the upper floors.

| 1.46 | 1.47 |
| --- | --- |
| ![The previous roofline above the scramble](review/light/tokyo-old.png) | ![A lit skyline above a clear Shibuya crossing](review/light/tokyo-new.png) |

## Banff · Stop 33 and Marrakesh · Stop 10

Younger firs now sit around taller ones. Each crown has tapered tiers that catch different amounts of light. In Marrakesh the roofs alternate between open courts, pools and shade slats. Both changes use the existing lots.

| 1.46 | 1.47 |
| --- | --- |
| ![Banff with repeated rows of round trees](review/light/banff-old.png) | ![Banff with uneven stands of conifers](review/light/banff-new.png) |
| ![Rectangular roofs under morning light](review/light/marrakesh-old.png) | ![Courtyard openings and shade structures at the edge of the market](review/light/marrakesh-new.png) |

## How the rendering works

[Ken Wong’s account of designing a mobile game around a fixed view](https://www.gamedeveloper.com/design/designing-the-surprise-mobile-game-hit-i-monument-valley-i-) informed the composition review. For Gridlock, the test was to compare the entire view with the HUD visible. On Sydney’s street the main opportunity was the bottom third of the frame. On Lombard Street it was the edge of the bend.

[NVIDIA’s overview of ambient occlusion](https://developer.nvidia.com/gpugems/gpugems3/part-ii-light-and-shadows/chapter-12-high-quality-ambient-occlusion) explains the soft shading that nearby geometry produces. The [district baker](../scripts/streetscapes/district_light.gd) records the highest solid near each point in a fourth channel of the existing 256 × 256 texture. The [shader](../assets/shaders/town_weather.gdshader) reads that height at two scales to cool sheltered areas. It offsets the samples away from vertical walls to reduce self-shadowing. The same height map helps suggest pier reflections. It cannot distinguish every layer of an overpass or reflect moving cars.

[Apple’s tile rendering overview](https://developer.apple.com/documentation/metal/tailor-your-apps-for-apple-gpus-and-tile-based-deferred-rendering) and [Godot’s GPU guidance](https://docs.godotengine.org/en/4.4/tutorials/performance/gpu_optimization.html) informed the budget. The new buildings join the static mesh. The height channel adds about 85 KiB of uncompressed texture data per loaded district including mipmaps. It reuses the two existing lighting reads. Water samples the height field once more. There is no extra camera or full-screen pass.

## Reproducing the comparison

The [capture script](../tests/district_capture.gd) runs the exported Web packs with Godot 4.7.2 Compatibility at 390 × 844. Both sides use seed 1725, 399 simulation steps and a decision every 45 ticks. The images are full frames. The [CSV](review/light/highlights.csv) uses zero-based board IDs, followed by optional time and weather enum values. Board 31 is World Tour stop 11. The script excludes the top 96 pixels, counts pixels with all three channels at or above 250 and separately counts pixels where any channel reaches 255. White paint and intentionally bright signs also contribute. These measurements flag scenes worth inspecting and cannot establish legibility on their own.

Across the 32 frames, the mean area with any channel at 255 fell from 1.889% to 1.281%. The area near white fell from 0.367% to 0.197%. Four views had more clipped color, with the largest increase of 0.046 percentage points on snowy Hilltop Circle at sunset. Check the paired frames for changes in the street itself.

For an interactive comparison, open [compare.html](review/light/compare.html) from a local checkout. Choose a street, then drag the divider or tap a version number. The viewer uses the PNGs alongside it and runs offline.
