# Loose Nuts! — Creative direction (reference)

**What this is:** the agreed creative identity of the game, gathered from the user's commissions
so later sessions don't have to reconstruct it. It describes *direction*. What is actually built
is listed in [PROJECT_BRIEF.md](PROJECT_BRIEF.md) ("Implemented vs. direction"), and only the
user approves turning any of this into a task (see [DESIGN_WORKFLOW.md](DESIGN_WORKFLOW.md)).
Items marked **(proposal)** are Claude suggestions awaiting the user's decision.

Sources: the user's commissions "V001 — The Garage" (2026-12-04), "First Playable — The Oil
Change" (2026-12-04) and "The Little Yellow Car" (2026-12-05), the Phase 1 approval
(2026-12-06), plus clarifications in conversation.

## Tone and look

- Humorous couch co-op for two local players: car repair as physical comedy.
  Tagline: *"We fix cars. Occasionally."*
- Rounded, colourful, toy-like cartoon 3D with soft, rich lighting; Overcooked (PS5) quality is
  the reference. Avoid voxel looks, primitive-assembled characters, generic low-poly, robotic
  humanoids, flat lighting and photorealism.
- Communicate visually rather than with heavy text. Personality, visual storytelling and humour
  come first.

## The travelling garage team

- The two mechanics are a **travelling team**. They drive to customers and workshops instead of
  necessarily owning each garage.
- Throughout the campaign they travel in **the same little yellow company car**, however
  prestigious their customers become. It is **never replaced** by a more expensive company car.

## The company car (the game's unofficial mascot; built 2026-12-06)

A fictional, adorable interpretation of a vintage Italian two-cylinder city car (inspired by
the classic Fiat 500, but not a copy of its design or branding).

- Pastel-yellow bodywork, cream roof.
- Rounded cartoon proportions, oversized headlights.
- Small roof rack carrying tools and equipment.
- "Loose Nuts!" branding on both doors.
- Charming, slightly worn appearance.
- Distinctive little vintage engine sound: an air-cooled two-cylinder that is rattly, eager,
  mechanically expressive and endearing (method: [audio/ENGINE_AUDIO.md](audio/ENGINE_AUDIO.md)).
  **Not generated yet** (ElevenLabs key quota); the car is silent until then.
- Built as `assets/models/car_company.glb` + `src/vehicle/company_car.gd`: brass hex-nut badge,
  chrome smile bumpers, roof rack with red toolbox, spare tyre and spanner, antenna bobble, duct
  tape, rust and primer patches, a canvas patch on the roof and one mismatched primer wheel. It
  drives on the map and is parked outside the workshop in rounds.

## Mission map (Phase 1 foundation built 2026-12-06)

- A charming **miniature 3D world**, not a conventional level-select menu. **Built:** a
  colourful island with one winding road, houses, trees, street lamps, clouds and sea.
- The yellow car **physically drives** between customer locations along roads, with subtle
  suspension movement, turning wheels and playful vehicle animation. **Built.**
- Controller-friendly navigation. **Built:** Left / Right drives, Up / Down picks the class.
- Star-based progression reusing the round's 0–3 stars (`RoundState`). **Built** (see below).
- **Independent selection** of garage (destination) and vehicle class. **Built.**
- Destinations (user-suggested, built as map buildings): Rusty's Garage, Downtown Motors,
  Highway Pit Stop, Heritage Motors, Turbo Works, Million Dollar Motors. **Every destination
  temporarily reuses the first-playable workshop interior** and is labelled
  "placeholder workshop" in the map and the round. Unique interiors are deferred.
- Further candidate locations (not built): residential neighbourhoods, industrial workshops,
  countryside garages.

### Progression rules (user-specified 2026-12-06; configurable in `config/progression.tres`)

- Each garage × vehicle-class combination keeps its own **best score and 0–3 stars**. Only an
  improvement on that best adds progression stars (best-only, so replays can't farm stars).
- Cumulative star thresholds — destinations: Rusty's Garage 0, Downtown Motors 2, Highway Pit
  Stop 5, Heritage Motors 8, Turbo Works 11, Million Dollar Motors 14. Vehicle classes:
  Junkers 0, Everyday cars 3, Muscle cars 6, Classics 9, Sports cars 12, Hypercars 15.
- **Never blocked:** thresholds are checked at load. If a configuration would make something
  unreachable (no free start, or more stars needed than the open jobs can give), the game
  lowers the effective threshold and logs a warning instead of trapping the player.
- A vehicle class **without real representative vehicles stays unavailable** ("No cars yet").
  Today only Junkers (the round's bubble car) and Muscle cars (the hot-rod coupe) have cars.

## Vehicle progression

1. **Barely Roadworthy (Junkers):** junkers and rust buckets. *Playable* (bubble car).
2. **Everyday Heroes (Everyday cars):** ordinary family cars and hatchbacks. *No cars yet.*
3. **American Muscle (Muscle cars):** oversized engines and powerful V8s. *Playable* (hot-rod coupe).
4. **Timeless Classics (Classics):** desirable vintage cars. *No cars yet.*
5. **Exotic Machinery (Sports cars):** high-performance sports cars. *No cars yet.*
6. **Obscenely Expensive (Hypercars):** spectacular hypercars. *No cars yet.*

A full vehicle catalogue (cars per brand and class) is deferred.

## Fictional automotive universe (Phase 1: data and badges built 2026-12-06)

Humorous fictional manufacturers that evoke familiar automotive personalities **without
reproducing real designs, logos or branding**. Keep a possible commercial release in mind. Each
manufacturer gets its own identity: characteristic proportions, colours, badge, model names and
engine profile.

The user's **provisional** list (2026-12-06) is built as data in `src/brands/brand_catalog.gd`
with an original badge each (`assets/graphics/brands/`, generated by
`tools/asset_gen/graphics.py`). Customer cars in a round carry the badge of a brand that makes
that car in the chosen class, and the map shows the brands of each class.

| Brand | Feel | Tagline | Badge (original drawing) | Classes | Engine profile |
| --- | --- | --- | --- | --- | --- |
| Fiasco | Italy-ish | Mostly Italian. Mostly working. | Smoke puff, spark and "F" | Junkers, Everyday | tiny air-cooled twin |
| Wobbelwerk | Germany-ish | Built to wobble. | Coil spring in a cog | Junkers, Everyday | clattery flat-four |
| Renoodle | France-ish | Joie de vroom. | Noodle tied in a knot | Junkers, Everyday | breathy small four |
| Bayerbolt | Bavaria-ish | Precisely too fast. | Lightning bolt in a hexagon | Everyday, Classics, Sports | straight-six with a bark |
| Baronstahl | Germany-ish | Engineered for monocles. | Monocle on a chain | Classics, Sports | refined V8 murmur |
| Schnellwerk | Germany-ish | Rear-engined. Forward-thinking. | Running hare | Sports | air-cooled flat-six howl |
| Furore | Italy-ish | Passion. Volume. Paperwork. | Erupting volcano in a triangle | Sports, Hypercars | screaming V12 |
| Lamborweenie | Italy-ish | Low. Loud. Long. | Dachshund in a stretched lozenge | Hypercars | shrieking V12 |
| Bellavelo | Italy-ish | Beautiful when running. | Swallow | Classics | rorty twin-cam four |
| Fumble | USA-ish | Built Fumble-tough. | Upside-down (unlucky) horseshoe | Junkers, Everyday, Muscle | lazy V8, backfires |
| Chevroloco | USA-ish | Loco motion. | Spiral | Muscle | big-block V8 |
| Brikk | Sweden-ish | Safely square. | Stacked bricks | Everyday, Classics | five-cylinder warble |

Model names in the round today: Fiasco Pandemonio, Wobbelwerk Puddel, Renoodle Le Wiggle and
Fumble Rustbucket (bubble car); Fumble Stampede and Chevroloco Thunderhog (coupe). The company
car is the **Fiasco Bambino** in the lore, but it wears only the team's "LOOSE NUTS!" door art
and a hex-nut badge.

**Naming and logo risk (for the user's decision; not legal advice).** Names that change the
core word read as parody rather than imitation: Fiasco, Wobbelwerk, Renoodle, Baronstahl,
Schnellwerk, Furore, Bellavelo, Fumble and Brikk. Closer ones to review before any commercial
use:

- **Chevroloco** keeps "Chevro" and **Lamborweenie** keeps "Lambor" from real marques.
- **Bayerbolt** echoes "Bayerische" (BMW) and the Bayer company; its bolt badge was kept away
  from Opel's ringed horizontal bolt (vertical bolt, hexagon, no ring).
- **Wobbelwerk:** its first badge (a W in a blue circle) looked too much like a well-known
  roundel and was redrawn as a coil spring in a teal cog without any letter.
- **Lamborweenie**'s black-and-gold scheme recalls a real marque's colours; the dachshund and
  lozenge keep the shape distinct.

Earlier brainstorm names (Voltswagen, BM Double-U, Mercedes-Bends, Porsh, Ferrargh!, Bug
Naughty) were dropped from the provisional list because they sit closest to real trademarks.

## Music: retro-funk identity

- The soundtrack identity is **playful retro instrumental funk**: slap bass, funky rhythm guitar,
  Hammond organ, clavinet, cheeky brass stabs, crisp acoustic drums, syncopated rhythms,
  infectious hooks, "vintage automotive cool", lighthearted comedy, loop-friendly arrangements
  and no dramatic endings. Instrumental only.
- The user's tracks live in their private Suno playlist **"Loose Nuts!"**:

| Track | Suno id | BPM | Character |
| --- | --- | --- | --- |
| Loose Nuts - Turbo Tunes | `a449c22b-5943-41ed-b2c0-53b7bcf4f771` | 120 | Relaxed groove ("energetic but relaxed") |
| Loose Nuts - Turbo Takedown | `780ff3e7-b7b6-40f8-ba9f-5e02f55234a7` | 145 | Frantic, escalating comedic chaos |
| Loose Nuts - Countdown to Crash | `9802fee1-fedf-4d51-bc70-b2310cbacca5` | 160 | Urgent countdown energy, stop-start |

  All three are Suno v6, style influence 0.84, weirdness 0.38–0.44, about 224 s long. The full
  style prompts are in the Suno library.
- **Mission map and travel: Turbo Tunes (120 BPM)**, confirmed by the user on 2026-12-06 and
  built in (one Suno download credit spent, as authorised). (proposal) The faster two could
  suit rounds and the final 30 seconds.
- Downloading a track costs one suno.com download credit, which needs the user's approval each time.
- In the game: `assets/audio/template_music_map.ogg` (trimmed to 222 s with a 1.6 s fade so
  it loops cleanly, OGG Vorbis q5), loaded through the `custom/` override resolver
  ([assets/README.md](../assets/README.md)); `custom/audio/music_map.ogg` replaces it.

## Audio budget rules

- Sound-generation credits are scarce: preserve the remaining budget and avoid unnecessary
  regeneration.
- Each audio task states its own generation cap and credit cap. Log the actual consumption in
  [audio/ENGINE_AUDIO.md](audio/ENGINE_AUDIO.md) (or a sibling log for other sounds).
