# Loose Nuts! — Creative direction (reference)

**What this is:** the agreed creative identity of the game, gathered from the user's commissions
so later sessions don't have to reconstruct it. It describes *direction*. What is actually built
is listed in [PROJECT_BRIEF.md](PROJECT_BRIEF.md) ("Implemented vs. direction"), and only the
user approves turning any of this into a task (see [DESIGN_WORKFLOW.md](DESIGN_WORKFLOW.md)).
Items marked **(proposal)** are Claude suggestions awaiting the user's decision.

Sources: the user's commissions "V001 — The Garage" (2026-12-04), "First Playable — The Oil
Change" (2026-12-04) and "The Little Yellow Car" (2026-12-05), plus clarifications in conversation.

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

## The company car (the game's unofficial mascot)

A fictional, adorable interpretation of a vintage Italian two-cylinder city car (inspired by
the classic Fiat 500, but not a copy of its design or branding).

- Pastel-yellow bodywork, cream roof.
- Rounded cartoon proportions, oversized headlights.
- Small roof rack carrying tools and equipment.
- "Loose Nuts!" branding on both doors.
- Charming, slightly worn appearance.
- Distinctive little vintage engine sound: an air-cooled two-cylinder that is rattly, eager,
  mechanically expressive and endearing (method: [audio/ENGINE_AUDIO.md](audio/ENGINE_AUDIO.md)).

## Mission map (direction, not built)

- A charming **miniature 3D world**, not a conventional level-select menu.
- The yellow car **physically drives** between customer locations along roads, with subtle
  suspension movement, turning wheels and playful vehicle animation.
- Controller-friendly navigation.
- Star-based progression. The existing round already awards 0–3 stars (`RoundState`). The map
  should reuse those stars rather than invent a second rating system.
- **Independent selection** of garage (destination) and vehicle class.
- Candidate destinations: small neighbourhood garages, residential neighbourhoods, industrial
  workshops, countryside garages, classic-car specialists, motorsport facilities, luxury
  dealerships, exclusive hypercar workshops.

## Vehicle progression (direction, not built)

1. **Barely Roadworthy:** junkers and rust buckets.
2. **Everyday Heroes:** ordinary family cars and hatchbacks.
3. **American Muscle:** oversized engines and powerful V8s.
4. **Timeless Classics:** desirable vintage cars.
5. **Exotic Machinery:** high-performance sports cars.
6. **Obscenely Expensive:** spectacular hypercars.

## Fictional automotive universe (direction, not built)

Humorous fictional manufacturers that evoke familiar automotive personalities **without
reproducing real designs, logos or branding**. Keep a possible commercial release in mind. Each
manufacturer gets its own identity: characteristic proportions, colours, badge, model names and
engine profile.

Brainstorm candidates from the user (they may be improved):

| Inspiration | Candidate name |
| --- | --- |
| Fiat | Fiasco |
| Volkswagen | Voltswagen |
| Renault | Renoodle |
| BMW | BM Double-U |
| Mercedes-Benz | Mercedes-Bends |
| Porsche | Porsh |
| Ferrari | Ferrargh! |
| Lamborghini | Lamborweenie |
| Bugatti | Bug Naughty |

**(proposal) Naming risk note for a commercial release.** Some candidates sit very close to real
trademarks, and parody protection for product names is uncertain. "BM Double-U" spells out BMW,
"Porsh" sounds identical to Porsche, "Mercedes-Bends" keeps the full word "Mercedes", and
Volkswagen itself used "Voltswagen" publicly in 2021. Safer patterns change the core word
(Fiasco, Renoodle and Lamborweenie already do). Claude can propose alternatives, but the final
names and any legal review are the user's decision. Badges and logos must be original drawings,
not modified real logos.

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
- The user asked for "our selected retro funk soundtrack" on the mission map during navigation
  and travel. **Which track is selected has not been confirmed.** (proposal) Turbo Tunes for
  map and travel (it comes first in the playlist and is the calmest); the faster two could suit
  rounds and the final 30 seconds.
- Downloading a track costs one suno.com download credit, which needs the user's approval each time.
- No music is in the game yet. The first OGG requires the `custom/` override resolver
  ([assets/README.md](../assets/README.md), guideline 3).

## Audio budget rules

- Sound-generation credits are scarce: preserve the remaining budget and avoid unnecessary
  regeneration.
- Each audio task states its own generation cap and credit cap. Log the actual consumption in
  [audio/ENGINE_AUDIO.md](audio/ENGINE_AUDIO.md) (or a sibling log for other sounds).
