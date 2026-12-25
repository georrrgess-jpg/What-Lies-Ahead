# What Lies Ahead

A single-player, first-person arcade zombie survival game made with Godot 4.

Twenty worlds, each one level: hold the ground around a loadout station through six to
nine waves (rushes, sieges, ambushes, bounties, a twist and a named alpha boss at the
end), spend tickets between waves, then follow the exit lights to the portal and step
through. Clearing a level unlocks the next world. The zombies hoard the arcade's **Arcade Tokens**;
pop one and you bank its token, and Tokens buy the best skins, sights, cells, gloves and more in
the **Shop**. Worlds 16–20 are the **Nightmare Midway**, the hardest levels in the game. New players start in **Boot Camp**, a short, skippable tutorial.
**Endless** mode (open from player level 1) is a run that never stops, in a burnt-out
city you buy your way through gate by gate (see [Endless](#endless-ashfall-city)) and, once you
reach wave 30, **Starlot Studios**, a haunted movie backlot (see [Starlot Studios](#endless-starlot-studios)).

| # | World | Level | Setting | New enemies |
| --- | --- | --- | --- | --- |
| 1 | Boardwalk Breakout | Prize Pier | Sunset amusement pier | Tourist Shambler, Lifeguard Runner, Boardwalk Bruiser |
| 2 | Neon Rooftops | Neon Skyline | Rainy rooftops above an arcade city, at night | Neon Punk, Hover Courier, Riot Bruiser |
| 3 | Abyss Aquarium | Tidal Tunnels | After-hours aquarium: glass tunnels, tanks and a kelp atrium | Deep Diver, Mascot Inker, Jelly Head |
| 4 | Dune Spaceport | Launch Pad 9 | Golden-hour desert spaceport around a rocket on its launch mount | Space Cadet, Jetpack Mechanic, Irradiated Hazmat |
| 5 | Frostpeak Resort | Summit Lodge | Twilight ski resort under the aurora | Ski Racer, Yeti, Frozen Tourist |
| 6 | Megamall Midnight | Midnight Mall | Retro-futurist shopping mall after closing time, two floors around a fountain under a glass dome | Mall Walker, Food Court Flinger |
| 7 | Jungle Expedition | Lost Temple | A jungle-adventure ride gone wild at golden hour: the Jade Idol's temple, a waterfall lagoon and rope bridges | Lost Explorer, Overgrown |
| 8 | Sugar Rush Factory | Candy Works | A sunlit candy factory hall: chocolate river, striped bridges, a colossal gumball machine and a taffy puller | Gummy Bear, Taffy Puller |
| 9 | Volcano Isle | Lava Lagoon | Tiki resort under an erupting volcano at dusk: lava river and stone bridges, observatory terrace, hot springs, beach | Fire Dancer, Tiki Bartender |
| 10 | Sky Carnival | Sky Harbor | Sunrise carnival on floating islands above a sea of clouds, with an airship at its mooring tower | Sky Diver, Balloon Vendor |
| 11 | Fright Fair | Ghost Train | Haunted midnight fairground under a full moon: a skull-mouthed ghost train, hall of mirrors, skeletal carousel, misty graveyard and a manor on the hill | Bedsheet Ghost, Pumpkin Head |
| 12 | Gold Rush Gulch | Boomtown | High-noon Wild West theme park: Main Street, a walk-in saloon and a runaway mine train looping over the street | Cowpoke, Prospector |
| 13 | Pirate Cove | Skull Harbor | Pirate harbour ride in a cliff-ringed cove at sunset: the boardable galleon Barnacle Queen, the Kraken Swing, stilt huts and a waterfall | Deckhand, Powder Monkey |
| 14 | Castle Kingdom | Royal Faire | A storybook faire on a spring morning before a toy castle: moat and drawbridge, wall-walks, jousting list, market and a dragon bouncy castle | Armored Knight, Jester |
| 15 | Toybox Town | Toy Shop | A giant toy shop at midnight, seen at toy size: letter-block towers, a two-storey dollhouse and a toy train looping overhead | Wind-up Soldier, Plush Brute |
| 16 | Big Top | The Grand Ring | A storm-lashed circus at night: a striped big top with three rings, bleachers up to galleries, rigging bridges over the floor, the animal-wagon yard and the sideshow alley | Stilt Walker, Cannon Clown (alpha: the Strongman) |
| 17 | Clockwork Tower | The Gearworks | Inside a carnival clock tower at night: turning gear floors, pendulum bridges, a gallery loop and a balcony under the moonlit clock face | Tin Automaton, Cuckoo (alpha: the Timekeeper) |
| 18 | Glasshouse | Night Conservatory | A Victorian conservatory at night: a domed palm rotunda with an iron gallery, palm-house wings with catwalks, a lily house with a bridge over the pond, flytraps, moonlight and fog | Thorn Shambler, Spore Bloat (alpha: the Venus Queen) |
| 19 | The Undercroft | Bone Catacombs | Catacombs beneath the fairground: a skull-lined ossuary hall with galleries, a collapsed crypt, a glowing mushroom cavern and an underground canal, on three levels | Mushroom Creeper, Bone Knight (alpha: the Ossuary Lord) |
| 20 | Thunder Speedway | Demolition Derby | A ruined night speedway under floodlights: banked turn, pit garages with a roof deck and bridge, grandstands, burning wrecks and a tunnel under the track | Pit Crew, Grease Monkey (alpha: the Derby King, who rams in a kart, then fights on foot) |

![Reference art (left) and the game (right)](references/comparison.png)

## Launching

**From the editor (recommended while developing)**

1. Install **Godot 4.7.1** (standard build, not .NET). Any 4.7.x should work.
2. Open Godot, choose **Import**, and select `project.godot` in this folder.
   The first open imports the assets, which takes a few minutes.
3. Press **F5** (Run Project). The game opens with its startup sequence, then the menu.
   On a fresh save it welcomes you and offers the Boot Camp tutorial.

The project uses the **Compatibility (OpenGL)** renderer, the lightest desktop option.

**From a build**: download the latest release from the
[Releases page](https://github.com/georrrgess-jpg/What-Lies-Ahead/releases/latest).

| File | Platform | Status |
| --- | --- | --- |
| [`WhatLiesAhead-windows-x86_64.zip`](https://github.com/georrrgess-jpg/What-Lies-Ahead/releases/latest/download/WhatLiesAhead-windows-x86_64.zip) | Windows x86_64 | Exported, **not run** (no Windows machine here) |
| [`WhatLiesAhead-linux-x86_64.zip`](https://github.com/georrrgess-jpg/What-Lies-Ahead/releases/latest/download/WhatLiesAhead-linux-x86_64.zip) | Linux x86_64 | Smoke-tested by the release workflow |

Releases are built on GitHub's servers by `.github/workflows/release.yml` (Actions tab →
*Release builds* → *Run workflow*, or push a tag such as `v1.2.0`): it installs Godot
4.7.1 and its export templates, imports the project, exports both platforms, has the
bot play two waves of the Linux build and publishes the zips. Release assets may be up
to 2 GB, so builds ship at full quality (model LODs and shadow meshes, lossless world
textures, Vorbis q6 music, 44.1 kHz sound effects); the old zips in `builds/` are gone.

Unzip and run the single executable. On Linux you may need `chmod +x WhatLiesAhead.x86_64`.
The Windows build is unsigned, so SmartScreen may ask for confirmation.

## Controls

| Action | Input |
| --- | --- |
| Move | W A S D |
| Look | Mouse |
| Sprint (forward) | Shift |
| Jump | Space (grace period after leaving a ledge, buffered presses; release early for a short hop) |
| Mantle / vault | Jump while pushing at a ledge 0.45–1.25 m high to climb onto it; at a run, thin obstacles up to 1.1 m are vaulted |
| Slide | C or Ctrl while sprinting (or as you land); a speed boost that follows slopes and tires when chained; jump out to keep its speed |
| Dash | V or the mouse's back button, on the ground: a quick burst toward the keys you hold (forward with none), every 1.2 s |
| Fire | Left mouse button |
| Aim down sights | Right mouse button (hold, or toggle in Settings) |
| Reload | R |
| Switch weapon | 1 / 2, or the mouse wheel |
| Start the next wave early | F |
| Throw (throwables) | G: hold to wind up with an arc preview, release to throw; tap to throw at once (pad LB). At the open loadout station G and LB keep their station jobs |
| At the loadout station: energy top-up / snack heal | E / Q |
| At the loadout station: overshield / damage boost | G / B |
| At the loadout station: swap the held weapon | Z / X (or ← / →) |
| Pause | Esc or P |
| Gamepad | Left stick move, right stick look, RT fire, LT aim, A jump, B slide, X reload, Y switch weapon, L3 sprint, R3 chain saw, RB dash, LB next station weapon, D-pad station purchases, Start pause, Back start the wave early; hits rumble the pad, an unplugged pad pauses the run, and the key prompts show pad buttons while a pad is in use (`scripts/player/gamepad_input.gd`) |

All of these are Godot InputMap actions (*Project → Project Settings → Input Map*); the
station swap and purchase actions and the dash are added at start-up (`scripts/weapons/loadout.gd`,
`RunDirector.ensure_station_actions()`, `Player.ensure_dash_action()`) if the project does not define them. Curbs up to
0.3 m are stepped over without jumping. **Settings** (main menu or pause menu) has look
sensitivity (1.00 = 34 cm per 360° at 800 DPI, the same at any window size), aim
sensitivity, hold or toggle aim, invert look Y, field of view (vertical), reticle style and
colour, optic reticle colour, gameplay tips, master, music, effects and
ambience volume, camera motion, camera shake, flashes, a High/Low graphics preset and
fullscreen.

## How a run works

- **Preparation → Wave → Break → … → Extraction**, with **Defeat** reachable from any wave.
  Prize Pier has 6 waves, worlds 2–15 have 7 and the Nightmare Midway (worlds 16–20) 9; a run takes about 6–12 minutes.
- **Difficulty** (chosen on the Play page): **Casual** (weaker, slower enemies, health
  back at every wave clear, 80% rewards), **Standard**, **Hard** (more, faster and
  angrier, 130% rewards) or **Last Ride** (opens at player level 20: zombies 30% tougher,
  20% harder-hitting and faster, bigger hordes that never let up, frequent specials, no
  healing, no relief and no checkpoints, so a fallen run is over; **double XP and
  Arcade Tokens**). The score is never scaled.
  Since update 27, worlds 5–15 add their own threat on top of the tier, climbing world by
  world (Summit Lodge: zombies 10% tougher and 8% harder-hitting; Toy Shop: 25% tougher, 18%
  harder-hitting, 14% bigger crowds, faster spawns and specials), and **Endless** is harder
  at every difficulty, Casual included (Standard: zombies 20% tougher, 22% harder-hitting,
  14% bigger crowds; Last Ride: 68% tougher, 70% harder-hitting). See docs/ROUNDS.md.
- **Rounds with a purpose.** Each wave has a kind and a name on its banner: standard,
  rush, siege (heavies first), ambush (every entrance at once), ranged, a **bounty**
  (a golden runner that flees with a ticket prize), a world **twist** (Jackpot double
  tickets, Blackout, Frenzy, Low Gravity, Whiteout, Power Cut, Monsoon, Sugar Rush,
  Eruption, Gale, Lights Out, Dust Storm, Broadside, Siege Engines, Wind-up) and a **finale** against the world's named alpha (Big Bruno, Captain
  Lockdown, Inky the Great, Chief Burnout, Old Frostbite, The Night Manager, The Idol
  Keeper, The Confectioner, Kahuna Krakatoa, Captain Cumulus, Ringmaster Rictus, Sheriff Rattlebones, Captain
  Barnacle, The Black Knight, The Toymaker). Every alpha has its own
  signature kit built from telegraphed moves (floor strikes in patterns, charges, sweeping
  beams to jump or hide from, shockwave rings, burrows, summons, arena events such as
  lights-out or ink at the screen edges), three phases with roars, armour plates that
  ignore headshots and a dazed weak spot that takes extra damage; the boss bar shows its
  epithet and phase. Boss fights last about 45 s for Big Bruno and up to 100 s later on.
  Surges announce the entrance a pack is coming from. Each wave is graded S/A/B/C by the health it cost, and the grade pays
  tickets. Full design: **[docs/ROUNDS.md](docs/ROUNDS.md)**.
- **Checkpoint.** Clearing wave 3 reaches the checkpoint: lose on wave 4 or later and the
  results screen offers **Continue** from wave 4 (full health, some tickets, 75% rewards).
- **Two weapons.** You carry a primary and a secondary, each picked from its own section
  in the **Arsenal** (18 primaries, 13 secondaries; a slot only takes its own class). Each
  keeps its own ammo for the whole run. Switching cancels a reload.
- **The loadout station** (each world has its own, with a tall beacon; a waypoint points
  to it during breaks) sells an energy top-up for both weapons, one heal per break (a
  boardwalk snack, a noodle cup, fish & chips, space rations or hot cocoa), an
  **overshield** (cells on the health bar that soak damage first) and a **damage boost**
  (+20% for the next wave), and swaps the held weapon for any unlocked weapon of its class
  (primaries in slot 1, secondaries in slot 2) for free.
  Runs start with 100 tickets, prices rise from world to world, and tickets left over at
  the portal turn into score. Every break also gives a small free refill, and a weapon
  that runs completely dry slowly recharges, so you are never left helpless.
- After the final wave the portal opens and the exit lights switch on. You must step
  through the portal to clear the level.
- **Score.** Kills score points (a headshot kill +50% with any weapon), multiplied by
  your combo (keep killing within about three seconds). Multi-kills, long shots, close calls, wave clears
  and flawless waves add bonuses. Your best score per level is saved and shown on the
  Play page.
- **Reading a fight.** Every enemy attack is telegraphed: a melee swipe winds up and only
  lands in front of the zombie, and ranged and special attacks (sprays, lobbed ink,
  snowballs, leaps, electric charges, rushes) have their own wind-up animation, sound and
  often a ground marker. An orange arc around the reticle warns about anything winding
  up off-screen; a red arc points at whatever just hit you. A headshot during a
  ranged wind-up cancels it, and so do a freeze or a heavy stagger (Scatter Blaster,
  Comet). Hits flinch zombies by their weight (heavies barely slow), headshots are judged
  against the actual head, and kills topple, faceplant, spin or (on a headshot) pop the
  head in confetti. Zombies flank and spread across routes, and when a squad-mate dies
  nearby they enrage briefly. Each world's own zombies lead its waves, and its final wave
  is its biggest.
- **World mechanics.** Neon Punks are beaten by closing in (up close they swipe instead
  of spraying); Riot Bruisers block frontal body shots until their shield breaks; Deep
  Divers' helmets shrug off headshots until cracked; Jelly Heads discharge an electric
  ring; Irradiated Hazmats leave a radiation cloud; Summit Lodge has a slippery frozen pond
  and a final-wave whiteout. Mall Walkers pump their arms, then power-walk at you and turn
  slowly (sidestep), and a headshot spills a Food Court Flinger's soda mid-wind-up;
  Overgrowns send a creeping vine line along the ground that bursts into slowing thorns;
  Taffy Pullers whirl and then yank you along a pink floor line, and Gummy Bears shrink
  and speed up as they are hurt; Lava Lagoon's eruption rains ember bombs, each marked by a
  glowing ring and a whistle; Sky Divers mark their landing with a ring and float down
  under a canopy (step out of the ring), and Sky Harbor's gale leans on you (the
  railings hold).
- **Midnight Mall** also breaks in upstairs through Retro Records, its shutter torn open
  from the service stairs, and upstairs zombies route round the shops.
- **Finished maps.** Every map was audited for unfinished or illogical spots: Tidal
  Tunnels' passages behind the fish-tank pillars and the tank shells facing the halls are
  finished walls and the touch pool shows its sea life; Midnight Mall's back rooms (loading
  dock, kitchen, cinema kiosks, the department store), Candy Works' named door bays and
  Sky Harbor's ticket office are furnished; Lost Temple's trails and Lava Lagoon's jungle
  trail continue past their gates, its lava fall pours down a rock chute and its beach
  stairs join the plaza; flickering seams on Tidal Tunnels and Neon Skyline are gone, and
  no entrance spawns zombies inside props or behind a railing (`tools/spawn_probe.gd`).

## Endless: Ashfall City

A burnt-out city at dusk under falling ash: burning wrecks, gutted buildings, police
lights and flickering neon. Hold **Ashfall Square** around the loadout station, then
pay tickets at its gates to open **Precinct 9**, the **Metro Line** (underground, a
stalled train), the **Neon Market** and the **Broadcast Tower** at the foot of the broken
skyscraper; the open city loops back on itself through the metro. Each district adds
its own entrances and zombies: the city's Commuters, Bike Couriers and Site Foremen;
**Riot Shields** (block frontal body shots until cracked, exposed after their rush),
**Tunnel Crawlers** (low, jinking, pounce) and **Firebugs** (fire bottles with a marked
landing ring); **The Wrecker** (wrecking-ball sweep with a floor telegraph, bulldoze
charge, falling concrete) comes every 10th wave. Waves never end and scale up (every
5th is a horde); pay to arm **fire and shock traps** in the districts, and a **supply
crate** parachutes in every 5th break. The run ends when you fall; your best wave,
score and districts are kept. The game has two modes: pick **STORY** or **ENDLESS** with
the large tabs at the top of the Play page (Tab or the gamepad's Y), or the **ENDLESS** tile
beside the story goal on the home screen (NEW until the first run, then the best wave).

Spend tickets at the **Upgrade Bench** (Ashfall Square and the Broadcast Tower) to take the
weapon in hand to Mk I (+30% damage), Mk II (bigger magazine, faster reload) and Mk III
(x1.7 damage, a violet glow) for the run, and grab the **power-ups** fallen zombies
sometimes drop: Double Tickets, Max Ammo, Blast Wave and Rapid Fire. Spawns are fair:
never in view or within 14 m, each wave pushes down two or three streets, and a surge is
announced with where it comes from ("PRECINCT 9, BEHIND YOU"). After every Wrecker comes a
breather wave. The city lives: ash storms come and go, lightning flickers behind the
skyline, a police helicopter sweeps the streets, and sirens, radios, alarms, buzzing neon
and dripping tunnels play where they are. Every district is a loop (Precinct 9 has a
second gate), with 21 entrances in all.

The city reads as one place out to the horizon: layered blocks and towers with lit and
burning windows, cranes, blinking beacons on the spires and a broken suspension bridge over
a river towards the sunset. District roofs glow in their colours, blocked alleys are police
cordons with signs, haze and fire escapes, and the rooms behind broken windows flicker with
lamps, TVs and fires. Every district has its own street life and story: a field-triage post
in Precinct 9, a noodle bar in the Neon Market, luggage left on the Metro platform, a
crashed KWLA news van and its camera crew at the Tower. And it moves: flags, banners and
laundry flap in the ash wind, traffic signals still cycle and abandoned cars flash their
hazards, video walls loop the emergency broadcast, crows wheel overhead, pigeons burst away
when you come near, paper blows down the streets, rats dart through the Metro, a burst
hydrant sprays the Square, and tracer fire and flares light the sky beyond the skyline.
(Generator: `tools/build_endless_city.gd` with `tools/city/city_skyline.gd`,
`city_streets.gd` and `city_life.gd`.)

Rewards: eight **Ashfall City camos** (waves 5-25 and opening each district), the
**Road Rager** (reach wave 10) and the **Mythic** finish **Last Light** (reach wave 30),
the rarity above Legendary, shown with an animated red-gold treatment. Rules, scaling
and the balance table: [docs/ENDLESS.md](docs/ENDLESS.md). The city has its own industrial
arcade theme (a heavier variant on boss waves), ruined-city ambience and its own sounds
for gates, traps, drops and a new best.

## Endless: Starlot Studios

Unlocked at Endless wave 30, on either map (the ENDLESS board has a tab per map and shows
your progress). A Hollywood backlot at night: searchlights, the studio water tower over the
**Front Lot**. Open **Western Street** (false-front saloons and a painted desert you can
walk behind, 600 tickets), **Soundstage 7** (a starship bridge set under the lighting grid,
1,000), the **Monster Lot** (a castle front, a foggy graveyard, a moon hung from a crane,
1,400) and **Premiere Boulevard** (the red carpet up to the Starlot Grand's marquee; the
Wrecker's ground, 1,800). Each district adds its extras in costume: cowpokes, space cadets,
pumpkin heads and plush brutes. Same rules, benches, traps and records as Ashfall City,
with its own monster-movie swing theme. (Generator: `tools/build_endless_studio.gd`.)

## Weapons

Every weapon's sounds are layered for punch: a sharp snap, the weapon's own body (its
gimmick: a popcorn pop, a bowling thunk, a rail crack), a low thump and a short slap-back
and room tail, with variants so autofire never repeats one sample; heavy weapons get more
sub and a longer tail, fast autos stay tight and sit under the big single shots
(`tools/weapon_punch.py` for primaries, `tools/audio_packs/_sidearm_fx.py` for sidearms).

| Weapon | Slot | Niche | Unlock | Notes |
| --- | --- | --- | --- | --- |
| Ion Carbine | Primary | Sustained fire | Start | Best sustained damage of the starters; fire in bursts or aim past 15 m |
| Scatter Blaster | Primary | Close range | Start | Nine pellets; one shot drops a tourist inside 10 m and staggers |
| Arc Coil | Primary | Crowd control | Player level 4 | Chain lightning locking onto the zombie nearest the crosshair; shock slows |
| Bumper Lobber | Primary | Area damage | Player level 6 | Bouncing gumball bombs with splash; shows its landing ring when aiming |
| Frostbite Cryo Beam | Primary | Lockdown | Player level 9 | Freezes zombies (they cannot attack, take +60% and shatter); passes through one |
| Ticket Ripper | Primary | Streak SMG | Player level 12 | Prize-ticket SMG at 15 shots a second: light (no slowdown, quick to aim and to fire out of a sprint), tight hip spread, strong up close and to mid range, fading past 25 m; every hit in a row ticks the drum's counter and 15 in a row print a golden WINNER ticket that pierces three zombies and pops a ticket burst; a miss resets the count |
| Gumball Drum Popper | Primary | Trick shots | Player level 15 | Semi-auto drum of bouncy gumballs: each ricochets up to twice (+25% per bounce) and bends toward a zombie, so bank shots round corners land; no splash |
| Popcorn Popper | Primary | Heat rhythm | Player level 19 | Full-auto kettle cannon that heats as it fires: cold, single kernels; warm, they pop in flight and land in small splash puffs; hot, buttered popcorn bursts wide and slows; overheat and the lid rattles and it jams for 1 s, so short bursts keep it hot; the glass dome of popcorn is the magazine |
| Toxic Ripsaw | Primary | Saw shotgun | Player level 20 | Semi-auto slime shotgun whose hits splat a slowing puddle; hold MELEE (T or middle mouse) to rev the chain saw, which saws through the rank and file (heavies and alphas take a third to a half) on a fuel rack that refills while resting or on reload; slows you while sawing |
| Whirligig | Primary | Crowd shredder | Player level 22 | Prize-wheel minigun: spins up for 0.4 s, then 18 rounds a second that pass through a second zombie; slows you while it spins; overheats |
| Lava Lampoon | Primary | Lane burner | Player level 24 | Full-auto lava-lamp blaster whose wax blobs count the magazine: warms up for 0.5 s, then grooves faster; every glob splats a small lava puddle (1.5 s, does not stack) that burns zombies walking through; the reload flips the lamp, and tapping reload while it is upside down skips to the twist-lock |
| Ground Control | Primary | Crowd marking | Player level 28 | Charge-and-release radar pings: a tap sends a small fast ring, three charge steps grow it to a huge slow ring that knocks the crowd back; rings pass through every zombie in them and bounce once off a wall, and every zombie they touch is outlined through walls for 4 s and takes +15% from every weapon; an overcharge (dish turns pink) releases a wide feedback blast, held too long the gun stalls |
| Riptide Harpoon | Primary | Heavy control | Player level 30 | Charged harpoon on a line: a full charge skewers four in a row and reels them toward you, staggering even Bruisers (+30% to heavies); best at mid range |
| Rail Lancer | Primary | Anti-heavy | Player level 34 | Charge shot; a full charge pierces a line and a full-charge headshot drops a Bruiser |
| Tin Sergeant | Primary | Marching squad | Player level 35 | Toy-chest launcher that lobs wind-up tin soldiers (up to six out; one more pops the oldest): each lands, winds up and marches on the nearest zombie by itself, then pops for 120 (less out to 2.6 m, light zombies see stars); a direct hit pops at once; hold aim to plant a "Fall in!" flag the squad rings and guards (6 s after the sights drop); soldiers run down after 12 s; bosses take 85% |
| Strike Zone | Primary | Lane bowler | Player level 38 | Bowling-ball launcher (two balls): hold to wind up a faster, harder roll; the ball drops with a thud that bowls over anything within 1.8 m, then rolls along the floor (aimed up at a ledge or at a zombie behind a low wall it is lobbed), follows slopes and bounces off one wall, bowling over every zombie in its lane (knocked flat for about a second, scattering like pins; heavies only stagger and a boss stops the ball dead); five in one roll is a STRIKE (DOUBLE!, TURKEY! on back-to-back rolls) and the ball comes straight back; after 3 s it sinks into a hologram gutter |
| Bullseye Longbow | Primary | Precision archery | Player level 41 | Hold to draw a carnival recurve (the limbs bend, the string pulls back), release to loose a real arrow on a slight arc (230, x2 head; a full draw passes through one zombie); at full draw a ring tightens for a short Bullseye window (0.26 s, 0.36 s aimed): x1.4, faster, through three zombies and pins the next; held past it the aim trembles; arrows stick and are picked up by walking over them; one arrow at a time, quick nock |
| Ringmaster | Primary | The Main Event | Player level 50 + 15,000 kills + Endless wave 25, or buy it in the Arsenal for 50,000 Arcade Tokens | Circus assault rifle with a three-ring marquee drum: full-auto 13.5 a second, 24 a round (x1.5 head), 60-round drum, the highest sustained DPS of any primary (heavies take 90%, bosses 65%); 18 kills fill the Spotlight (headshot kills double, shown on the drum's bulbs); hold aim with it full for the Main Event: 6 s at 16.7 a second, spotlight rounds through a second zombie, chaining confetti pops on kills (26 within 2.6 m, heavies half); drum-swap reload; inspect with a 1-in-15 Curtain Call |
| Teacup Twister | Primary | Crowd gathering | Player level 43 | Lobs a spinning teacup that opens a whirl where it lands: the crowd within 7 m is dragged into a spinning cluster (no attacks while it spins, and not caught again for 2 s after a pop), takes spin damage, then the cup pops and flings it out; Bruisers, Yetis, alphas and bosses are only slowed and keep swinging, and a cup landed on one rides with it |
| Big Wheel | Primary | Burst rifle | Clear The Grand Ring | Three-round bursts (44 a round) from an 18-car Ferris-wheel magazine on the flank, turned toward you so each shot turns the wheel one car; wheel-swap reload with a flick spin; rare Fireworks Night inspect |
| Hot Rod | Primary | Heavy lever-action | Clear The Gearworks | Flame-painted hot-rod rifle: heavy single shots (180) that pierce one zombie, the lever worked after every shot; 7 rounds loaded one at a time through a side gate; the inspect revs the engine and spins the rifle |
| Road Rager | Primary | Boomerang sweeper | Endless wave 10 | A hot-rod pitching machine: the spinning hubcap hits every zombie out and back; hip throws loop wide, aimed throws go straight out and back; a caught hubcap goes back in the magazine (a catch mid-reload cuts it short), and four hits in one throw turn it gold (+50%) |
| Glow Blade | Melee | Mobility | Start | Neon switchblade that flicks open on the draw (key 3, the wheel, or MELEE for a quick slash with any gun); +15% move, sprint and slide speed while held; light slash 45 (0.48 s, two zombies in a 2.4 m cone), hold AIM and release for a heavy slash up to 120 that staggers all but heavies; backstabs x2; heavies, alphas and bosses take 55%; no ammo, no reload |
| Ticket Flipper | Melee | Lunge | Level 17 | Prize-ticket butterfly knife that flips open on the draw and fidgets shut and open at rest; +20% move, sprint and slide speed while held; light slash 36 (0.45 s, two zombies in a 2.3 m cone); hold AIM (it flips faster as it charges) and release to lunge forward up to 11 m/s into a heavy slash up to 105; heavies, alphas and bosses take 55% |
| Swirl Smasher | Melee | Sugar shards | Level 25 | Giant rainbow swirl lollipop club; wide sweeps of 68 (0.75 s, up to four zombies in a 2.7 m, 65-degree cone, strong knockback); hold AIM (the candy spins up) and release for a smash up to 150 that cracks the candy: sugar shards slow every zombie within 3.2 m for up to 2.6 s and deal 18 to the others; heavies, alphas and bosses take 60% |
| High Striker | Melee | Ground slam | Level 39 | The strongman mallet; very slow (90% move speed): a light swing of 98 every 1.0 s hits up to three zombies in 2.9 m; hold AIM to haul it overhead (the puck creeps up the scale) and release to slam the ground, up to 225 on a direct hit, while the puck rings the bell and the shock stuns (interrupts, slows 1.6 s) and hurts every zombie within 4.2 m; heavies, alphas and bosses take 60% |
| Jester's Jinglestar | Melee | Encore | 500 melee kills | Court jester's flail: a star-ball bell on a simulated gold chain; figure-eight swings of 60 (0.68 s, three zombies, 2.85 m, 58°); hold AIM to whirl it overhead, release to slam up to 160; ENCORE: hits within 1.6 s stack 4 steps (7% faster each), and at full every hit rings a 3 m jingle shockwave (24); a miss or a pause resets it; heavies, alphas and bosses take 55% |
| String Theory | Melee | Reach and spacing | Player level 52 | Festoon whip: a rope of fairground bulbs that reaches 4.6 m and catches up to three zombies; the last 1.3 m (the tip) cracks for far more damage and a stagger, the middle hits normally, and a slap at point-blank is weak; hold AIM for an overhead crack down a lane; heavies, alphas and bosses take 55% |
| Pulse Pistol | Secondary | Precision | Start | Three body shots or two headshots drop a tourist; a rested shot flies dead centre |
| Comet Hand Cannon | Secondary | Mid-range burst | Player level 2 | Three-round burst that knocks standard zombies out of their swing |
| Dunk Tank | Secondary | Soak and push | Player level 7 | Full-auto water jet (under 24 m) that pierces one zombie and pushes; soaked zombies are slowed and take +25% damage from every weapon for 3 s |
| Markdown Marker | Secondary | Mark-down | Player level 11 | Price-tag labeller: each semi-auto tag dart sticks a bright sticker that marks the zombie down +10% from every weapon (up to three, 7 s); a hit on a full stack sets off a Clearance Pop (34 to it, splash and a tag on every zombie within 3.2 m, two tags back in the roll; heavies take half the pop) |
| Shutterbug | Secondary | Crowd stun | Player level 13 | Flash camera: each shot hits every zombie in a 12 m cone (no headshots, weaker toward the rim and far end) and dazzles it: knocked out of its swing, staggered (each zombie once per 2.5 s; heavies and alphas are only slowed) and seeing stars; aiming zooms the flash (narrower, longer, x1.3) |
| Jack Pot | Secondary | Area denial | Player level 16 | Mortar pistol that lobs jack-in-the-box mines (up to three out; one more pops the oldest): each lands, winds up for 0.8 s and arms; a zombie within 2.5 m sets it off and a clown on a spring punches it into the air (85, stunned, seeing stars) while the burst hits everything within 2.6 m; a box that hits a zombie in flight pops at once; heavies only hop and stagger, bosses take 90% and are never launched or stunned; boxes stay out when you switch guns |
| Sparkler | Secondary | Spray and burn | Player level 18 | Full-auto firework machine pistol; every hit adds a fizz burn stack (up to six) that keeps burning; the fuse burns down with the magazine |
| Coin-Op | Secondary | Streak sustain | Player level 22 | Full-auto arcade token machine pistol (12 a second, strong only up close): every third kill and every headshot kill pays a Free Play token, 4 rounds straight back in the magazine; held past a second it tilts (up to 15 a second, wider spray, TILT lamp and rattle); tokens glance off heavies and alphas (85%); the reload slaps the coin return and breaks a hologram token roll into the slot |
| Ring Toss | Secondary | Ricochet | Player level 26 | Throws a glowing hoop that ricochets through up to three zombies (each ricochet 55% of the last; the first hit, all a lone boss takes, is full damage) and flies back to be caught; a headshot "Ringer" flashes gold and does double damage |
| Yo-Yo Loco | Secondary | Precision and grind | Player level 27 | Snaps a yo-yo out on a glowing string (15 m) and zips it back: one zombie per throw, headshots double (one drops a tourist), the round trip sets the pace; hold the trigger through a hit for a Sleeper that grinds that zombie harder and harder (up to 300 a second) and slows it, at a round of string wear per 0.55 s; aimed, it Walks the Dog along the floor, tripping every zombie it passes (a small hit and a slow, light ones stumble) |
| Sarsaparilla Six | Secondary | Fan the hammer | Player level 29 | Soda-pop six-shooter: tap for accurate shots (46, x2 head, ~4/s) or hold to fan the cylinder empty in 0.7 s with rising spread; the sixth round is the Last Call (x1.6, a shove and a 16 soda pop within 2.2 m); a cylinder ring under the crosshair counts the rounds; speed-loader reload |
| T-Minus Six | Secondary | Lock-on swarm | Player level 32 | Six-rocket pod: hold aim and the radar paints the zombie nearest the crosshair every 0.33 s (one lock per rocket, spread over a pack, one spare on a zombie already painted to drop); the trigger launches the swarm, corkscrewing onto the painted heads (46 a rocket, x1.6 on heads, less on heavies, small splash); unpainted it dumb-fires one straight rocket; faster reload with rockets left |
| Claw Grabber | Secondary | Claw on a cable | Player level 33 | Claw-machine pistol: the claw (85, x1.6 head) yanks a light zombie to your feet, bowls it over and Prizes it (+35% damage taken for 4 s); heavies and bosses are Prized but too big to lift; hold the trigger as it grips a heavy, wall or floor to reel yourself there (16 m, walkable floor only, 3.5 s recharge); 6 credits, token-slot reload |
| Balloon Darter | Secondary | Tag and pop | Player level 37 | Quick darts tie a balloon onto each zombie they hit (up to four); 0.9 s after the first dart the bunch pops for 28 a balloon and splashes its neighbours, setting off their balloons in a chain |
| Flare Fun | Secondary | Fire and light | Clear Night Conservatory | Break-action flare pistol (135 a hit): each flare sets a zombie alight (the fire catches on its neighbours) and burns 5 s where it lands, lighting the area; snap-open reload; rare confetti inspect |
| Kaleidoscope | Secondary | Prism hand cannon: a lobbed glass marble for 200 direct that bursts in a 3.2 m kaleidoscope nova (a rainbow mandala on the floor) and throws 6 homing prism shards that ricochet once; the best crowd-clearer of its tier | Clear Bone Catacombs | Brass and glass, its tube of coloured glass turns as it fires; 5-marble cartridge, 0.6 s a shot, 2.0 s reload; rare inspect blooms the kaleidoscope |
| Loop-de-Loop | Primary (SMG) | The strongest SMG: Lift Hill ramps it from 11 to 20 shots a second while you hold the trigger, and at the crest every 6th round loops through the air into a second zombie for 1.5x | Player level 50 + clear Demolition Derby + 20,000 kills, or 25,000 Arcade Tokens | A coaster car with a neon loop-the-loop magazine of glowing carts (the carts are your ammo) that you aim through; mag 64; took level 50's Grand Finale finish (now in the Shop for 3,000) |
| Light Fantastic | Primary (laser) | A laser light show: from the hip five coloured beams fan across the crowd (at most two count on one zombie); aim and the fan snaps shut into one white beam for single targets | Player level 86 | A stage-lighting truss with a mirror-ball magazine and five moving-head lamps; first-pass build from update 30 part one, polish and balance review continue in part two |
| Grand Prize | Secondary | The best secondary in the game | Clear Demolition Derby | Gold-plated .50 hand cannon: one-shots regulars, two hits on bruisers; 7 rounds, a long ported barrel with marquee bulbs, heavy kick and a slow reload are its only cost; hologram-magazine reload; rare JACKPOT inspect |

`python3 tools/balance_report.py` prints each weapon's time-to-kill, sustained DPS and
ammo economy from data. The latest balance pass (about 150 bot runs) evened the worlds
out: alphas get tougher world by world (Big Bruno 1,800 hp up to Captain Cumulus 2,500
in world 10),
finale spikes and projectile volleys were eased, and the weaker weapons (Ion Carbine,
Cryo Beam, Bumper Lobber, Rail Lancer) were buffed; the bot now clears 50 of 55 Standard
runs and 11 of 17 Hard runs on worlds 1-5, and 11 of 12 Standard runs on worlds 6-10.
Details in [docs/ROUNDS.md](docs/ROUNDS.md).

Weapons fire at exactly their data rate. Spread blooms under sustained fire and recovers
shortly after the trigger rests, so bursts and aiming down sights matter at range.
Every weapon has its own model, holographic reload animation, sounds and reticle.

**Aiming down sights** runs on the render clock: the zoom and the sight share one eased
curve and recoil is spring-followed, so aiming and firing are smooth on 60–240 Hz
displays (`tools/feel_probe.gd` counts per-frame hitches). It brings the weapon's real
sight to your eye on every weapon: the camera looks along the sight line (each model has a `SightMount` rail point and a
`SightPoint` eye line), the view zooms by the weapon and optic, spread tightens, and the
hip reticle gives way to the optic. **Sights** are per-weapon cosmetics (Locker tab
*Sights*): iron sights, Red Dot, Holo Ring, Chevron, Prism 2x, Lancer Scope and shop
optics (Bullseye, Sweetheart, Lucky Star, 8-Bit). Optics are 3D models with a collimated
reticle lens, so the dot stays on target as the weapon sways; the reticle colour can
be set in Settings. Code: `scripts/weapons/sights/`; check every weapon × sight with
`tools/ads_audit.gd`. Fire modes are data (`WeaponData` fields for burst, charge,
beam, projectile and splash, pierce, chain, chill/shock and heat), implemented once in
`scripts/player/weapon_controller.gd` and `scripts/weapons/`. A weapon can add its own behaviour with a `WeaponMode` script
(`WeaponData.mode_script`, `scripts/weapons/modes/`): the Whirligig's spin-up, the Drum
Popper's ricochet rounds (`RicochetRound`), the Riptide's reel (`HarpoonLine`), the Toxic Ripsaw's chain saw on
the `melee` action (`WeaponMode.melee`, damage through `WeaponController.melee_hit`), the Shutterbug's
flash cone (`Dazzle`) and the Balloon Darter's balloons (`BalloonBunch`).

## Throwables

A fourth loadout slot, thrown with **G** (pad **LB**). Hold to wind up: the off hand draws the item
back over the shoulder and a dotted arc with a landing ring shows where it will land; release to
throw with a full follow-through while the weapon dips and comes back. A quick tap throws at once.
Each item has two charges a run, refilled at the loadout station.

| Throwable | Effect | Unlock |
| --- | --- | --- |
| Cherry Bomb | Frag: blast and knockback; cookable | Starter |
| Taffy Snare | A sticky taffy puddle that roots and slows zombies | 1,500 Arcade Tokens |
| Pinwheel Flash | A spinning firework that stuns and marks zombies through walls | 2,500 Arcade Tokens |
| Decoy Duck | A squeaky wind-up duck that draws zombies, then pops | 3,500 Arcade Tokens |

Pick and buy them in the Arsenal's **THROWABLES** category. They are data (`ThrowableData` in
`data/throwables/`, code in `scripts/throwables/`). Every item has its own grip, and
`tools/throw_grip_audit.gd` (`python3 tools/dev/check.py throwables`) checks the hand in each key pose
(held, wind-up, release): the forearm runs back toward the elbow, fingers and thumb touch the
item without cutting into it, the palm faces it and the joints stay within human limits.

## Progression, Arcade Tokens and the Shop

**Update 30, part one.** The player level cap is 100 (levels 2-50 cost what they did; from 50 each
level costs 21,400 XP plus 150 per level above 50). XP that a save banked past level 50 counts in full:
on first load the Tokens for the new levels are paid once and a "LEVEL CAP 100" card says what
changed. Levels 51-100 pay Tokens, and levels 52 and 86 unlock String Theory and Light Fantastic;
their cosmetic rewards, two more weapons (Cold Reading at 61, Star Turn at 73) and the menu rebuild
arrive in part two. **Ascension:** a weapon at mastery rank 10 can be ascended in the Arsenal, up to
five stars. Nothing owned is reset; only the shown rank restarts. Each star gives that weapon +2%
damage and pays Tokens. Rules and numbers: `docs/ASCENSION.md`.

- **Prize Prints.** The **Prizes** page has five tabs: **Capsules** (the machine, with
  OPEN, OPEN 5 and BUY), **Collection**, **Trade-Up**, **Credit Counter** and **Odds &
  Info**. An opening plays full screen: the crank turns, the capsule wobbles longer the
  rarer it is with coloured light leaking from its seam, bursts in a rarity reveal
  (Legendary turns the screen gold), and the print lands on a 3D turntable while its
  traits stamp in. A trade-up is **Prize Fusion**: five prints load into a hologram
  chamber, dissolve into light and are rebuilt as one print of the next rarity. Every Prize Capsule drops
  a unique *print* of a weapon finish with rolled traits: a pattern seed (where the
  stripes, spots and camo fall), a shine grade (Factory, Polished or Mint), sometimes a
  rare print (Glitter 1 in 20, Holo 1 in 50, Gold-ink Misprint 1 in 100) and a serial
  number per finish (#001 First Edition, #002-#010 Low Serial, #007/#077/#777 Lucky 7s).
  Odds are published (62 / 27 / 9 / 2%) and a luck meter guarantees an Epic within 10
  capsules and a Legendary within 40. Capsules come from alphas, bounties, the day's first
  clear, contracts and milestones, or 500 Arcade Tokens each (never real money). Prints are
  collected, inspected, favourited and equipped per weapon; five prints trade up into one
  of the next rarity, and repeats recycle into Capsule Credits for the Credit Counter.
  Two series: Series 1 *Boardwalk* (36 finishes) and Series 2 *Midnight Marquee* (32
  capsule-only finishes, 13 animated, four named chase prints that react to kills); pick
  the series on the Capsules tab.
  `tools/print_probe.gd` simulates 10,000 capsules against the published odds.

- **Arcade Tokens** ("Tokens") are the permanent base currency. Popping a zombie banks the token it hoarded (you see
  it spin into the counter), and waves, clears, leftover tickets, every player level, every
  mastery rank and contracts pay more. Arcade Tokens buy **cosmetics only**, never power.
  Numbers and design: **[docs/ECONOMY.md](docs/ECONOMY.md)**.
- **Player level** (1–50): every level pays Arcade Tokens and gives exactly one thing (a weapon
  or a cosmetic); every fifth level is a bigger reward. A first session of three runs
  reaches about level 7, the cap about 64 clears. Levels 41-50 carry the Teacup Twister
  (43) and a teacup-ride set: the Spinning Teacup charm, the animated Teacup Ride (45) and
  Grand Finale (50) finishes, and the Living Legend title. A save from before the cap went
  up keeps its XP (XP past 40 counts, its levels' Arcade Tokens are paid once) and keeps the
  Teacup Twister if it already had it.
- **Contracts** (Career page): three active goals at a time (kills with a weapon,
  headshots, waves, bounties…) that pay XP and Arcade Tokens and are replaced when done, plus
  eleven one-time milestones.
- **Weapon mastery**: 10 ranks per weapon in Bronze, Silver, Gold, Diamond and Prismatic
  tiers, earned by using that weapon. Ranks unlock mastery camos and badges and pay Arcade Tokens.
- **Shop**: 239 items (376,500 Arcade Tokens in all), every price a multiple of 250: Common 250,
  Rare 750, Epic 1,500, Legendary 3,000, and the best items each on their own price up to
  Wind-Up Wally at 10,000 (operators, then animated finishes, gloves and kill effects).
  The Mythic operator **Madame Fortuna** costs 20,000, twice Wind-Up Wally: she has her own
  spotlight above today's picks and is never discounted. A common or rare is
  affordable after a run, a legendary after about four, Wind-Up Wally after about nine and
  Madame Fortuna after about eighteen. Four items a day are featured at 20% off (always a round number). Every item
  has a 3D preview and a confirm step. Station prices in tickets are multiples of 25 and
  rise world by world.
- **Locker**: 513 cosmetics in eleven categories: 19 operators (characters that also set
  your first-person arms; the Mythic **Madame Fortuna** wears an animated aura of a floor
  sigil, a crystal ball, orbiting fortune cards and sparkles wherever she is shown),
  130 weapon finishes (including 28 animated shaders: marquee bulbs, data rain, lightning,
  aurora, warp speed, liquid mercury, stained glass, Insert Coin's arcade screen, Kintsugi's
  gold seams, a Koi Pond, ticking Clockwork, Hot Rod flames, Holo Tiger foil, a Treasure Map
  that draws itself, a flickering Ghost Train, Jackpot reels, a Multiball pinball table, and the **Mythic** **Celestial Midway** (50,000
  lifetime kills): a night sky in layers behind the glass, self-drawing gold constellations,
  pierced gold filigree, and a shooting star across it on every kill…), 26 sights
  (Mission Control's radar reticle sweeps), 45 energy cells (with moving patterns: bubbles,
  lava, slosh, warp, a pixel chomper, circling koi…), 35 decals, 34 charms (a Ferris wheel,
  a UFO, a teacup, a pinwheel and a disco ball that spin), 28 gloves (with real shapes:
  gauntlets, tape, mitts, wraps, fins, studs, crystals, claws), 28 kill effects (disco
  ball, slot-machine 7s, black hole, snow globe, an arcade K.O.!, balloons that lift the
  zombie away, a rainbow with a pot of gold, a flying-saucer abduction…), 21 tracers, 57
  banners (many with animated scenes) and 80 titles, grouped as CHARACTER, WEAPON, EFFECTS
  and PROFILE, plus a
  **Prints** tab for your Prize Prints. Each tab has search, sort (featured, rarity up or
  down, name, newest) and filters (owned, locked, for sale; where it comes from), kept per
  tab. Weapon items are customised for the weapon picked at the top. Everything shows in a
  live preview; double-click to equip.
  Earned items (level track, world sets for each first clear, mastery camos, milestones)
  are never sold.
- **The Rarity Code** (update 26): a cosmetic's rarity says what it does. **Common** is
  paint, still and plain; **Rare** is a pattern or a special material, still; **Epic** is
  alive: something on it moves; **Legendary** is reactive: it moves, reacts to your kills (a
  gold sweep across a skin, a cell flare, a charm jolt, a reticle flash) and keeps a kill
  tally, shown on the signboard and when you inspect the weapon; **Mastery** is earned and
  never sold; **Mythic** is everything above plus an aura. The signboard names the trait
  ("LEGENDARY · REACTIVE") and a **Rarity Guide** opens from it. 26 items that already moved
  are now Epic (items you own stay yours), Epic titles shimmer and Legendary titles are gold
  foil; `check.py rarity` keeps all 623 items to the code.
- **Cosmetic card art** (update 26): every card wears its rarity: slate for Common,
  pinstripes and a silver edge for Rare, twinkling sparkles for Epic, a gold sunburst with
  filigree corners and a foil sweep for Legendary, circuit chevrons and the rank for
  Mastery, red-gold flow and embers for Mythic, with a rarity glow, a gem and tier pips.
  Thumbnails are larger and hero-lit with a rarity-coloured rim light, and the cards on
  screen bake first. Kill effects, tracers, cells and sights are redrawn as glossy,
  outlined illustrations (a popcorn bucket, a slot machine, a disco ball, glass-capsule
  cells, lit sight lenses); Epic and above animate, and Reduce motion holds them still.
- **Results screen**: score count-up with breakdown, wave grades, Arcade Tokens earned with their
  sources, mastery XP per weapon, the Career card (XP bar, level-ups, contracts, new
  rewards) and your player card; after a clear, **NEXT WORLD** goes straight on; after a
  defeat past the checkpoint, **CONTINUE**.
- Progress is kept whether you win, lose or quit from the pause menu. Saves from before
  this update are migrated and get **back pay** in Arcade Tokens for the levels, ranks and clears
  they already earned.

## First steps: Boot Camp and onboarding

On a fresh save the game welcomes you with three short cards (who you are, the outbreak,
Arcade Tokens), then offers **Boot Camp**: a 4–6 minute hands-on course on a training midway
behind the pier, run by BOLT, a carnival barker-bot. It teaches one idea at a time with a
checklist: look, move, sprint, jump, mantle, vault and slide; pop-up targets, aiming down
sights at a far target, headshots, reload and switching; then live fire against slow
zombies, a telegraphed attack to dodge, a ranged special, the loadout station with free
tickets, a mini wave and the portal. There is no fail state. It can be skipped at any
time (hold to skip at each section, or *Skip tutorial* in the pause menu) and replayed
from the title screen; finishing pays 200 Arcade Tokens and the *Pier Patrol* title once, then
**Deploy to Prize Pier** starts the first real run with a guided first deployment.
During the first runs, small one-time hint cards explain the station, low energy, each
special enemy's tell, the portal and the checkpoint (switch them off with *Gameplay
tips*); menu pages show a single coach mark the first time they open. Returning players
get a short welcome-back card instead. Code: `scripts/onboarding/`, level
`tools/build_boot_camp.gd`, data `data/tutorial/`.

## Main menu and the startup screen

The **startup screen** opens on a soft, low score and quick wordless vignettes from the
game, reveals the logo as a marquee sign with chasing bulbs, shows the feature counts,
then holds on *PRESS ANY KEY* over the live menu backdrop; any key skips it, and it plays
once per session. The menu is styled as a **carnival arcade at sunset** (marquee signs,
riveted teal frames, cream signboards; see **[docs/UI_STYLE.md](docs/UI_STYLE.md)**) over a
live 3D booth and the selected world. A top bar shows your level, XP and Arcade Tokens on every
page. The **home screen** (redesigned in update 25) puts PLAY and a section list down the left
(Endless, Arsenal, Locker, Shop, Prizes, Career, Settings, each with a note and a badge for
what is new, sliding in when highlighted), and a full-width world showcase over the live
backdrop on the right: the world PLAY opens, with a pager through the worlds you have opened
and your operator; below it the **Nightmare Midway** strip shows the five hardest worlds
(cleared, open or locked, with what opens each), then your player card, contract and the
Shop's pick. Every other page shares one header: a title plate (icon, a one-line purpose,
the title, an accent rule), key hints (Q / E, LB / RB on a pad) and section colours;
Settings has section tabs. Pages: **Play** (world track with key art, progress stars, the zombies that wait
there, difficulty, loadout, Deploy), **Arsenal** (a showroom over the sunset pier: the weapon's
real model on a teal pedestal, drag to turn it; Primary / Secondary categories and the two
loadout slots on the left, name, stats, mastery and EQUIP on the right, a paged dock of weapon
cards below), **Locker**, **Shop**, **Career**
(level track, contracts, milestones) and **Settings**. The live backdrop loads worlds on
a background thread and is trimmed for the menu (no gameplay nodes, hidden props it
cannot see, short shadows), and pages are built lazily, so the menu stays smooth
(`tools/menu_probe.gd` lists every slow frame with its cause). Loading screens show the level's
key art with a slow pan, the difficulty and a tip. The HUD, pause menu, loadout station
panel and results use the same kit.

**The trailer.** *WATCH TRAILER* on the title screen (it also plays as an attract mode
when the menu sits idle) runs a 56-second in-engine trailer cut to a 120 BPM score built on
the menu theme's hook: a wordless cold open (a holographic reload in the dark, muzzle-flash
lunges), the logo slam, all fifteen worlds a beat each, five alphas with their epithets on the
hits and the march of the whole cast, "lock and load", then the drop into play (the Ticket
Ripper's WINNER round in slow motion, four close-up reloads each from its own angle, a vault
and a slide, a half-time headshot through a sight, Cryo shatters, a gumball blast, Coin-Op's
FREE PLAY), Endless in Ashfall City, Last Ride, animated finishes, the 19 operators and Prize
Prints, and a finale at dusk with the squad facing the horde. Every section lands on a bold
card slammed on its musical hit.
Heavy shots are built ahead and every set's materials are warmed before its cut, so playback
never hitches at a cut. Any key returns to the menu. A rendered copy is in
[`media/what-lies-ahead-showreel.mp4`](media/) (`tools/render_showreel.sh` renders it;
see **[docs/SHOWREEL.md](docs/SHOWREEL.md)**; `tools/video_motion_report.py` flags
repeated frames, hitches and speed jumps in a render).

## Developer menu

Settings has a DEVELOPER button. It asks for a four-digit access code on a keypad
(typed digits work too), then opens the developer menu over whatever is on screen,
the main menu or the paused game (open it from the pause menu's Settings to use it
in a run). The code is stored as a SHA-256 hash in `scripts/autoload/dev_tools.gd`.
It is a convenience lock only: anyone with the game files can get past it.

| Tab | What it does |
| --- | --- |
| Player | God mode, infinite ammo, damage x5 / x25 / one hit, freeze zombies, move speed, moon jump, game speed 0.25x to 3x |
| Run | Heal, refill ammo, kill every zombie, start the next wave, add tickets (disabled outside a run) |
| Account | Add Sparks, set the player level, unlock everything (session), clear all worlds, grant all cosmetics |
| Info | Live FPS, frame time, level, difficulty, world, wave, tickets, zombies alive, health, position, FPS overlay |

Cheats last for the session and a pink DEV chip shows what is on. While one is on, best
scores and Endless records are not kept. The Account buttons change the save for good.
Probes: `scripts/dev/dev_menu_probe.gd` (Settings) and `scripts/dev/dev_cheats_probe.gd` (in a run).

## Editing the game data

Everything you would normally tune is a Godot Resource under `data/`. Open a file in the
Inspector, or edit the `.tres` text directly. Content is **discovered by folder**: drop a
new file in and it appears; there is no catalog to edit.

| What | Where |
| --- | --- |
| Weapons (damage, fire rate, magazine, spread, recoil, ADS, fire mode, unlock, viewmodel placement) | `data/weapons/*.tres` |
| Enemies (health, speed, damage, attack timing, behaviours, flanking, outfit and accessories) | `data/enemies/*.tres`, `data/enemies/<world>/*.tres` |
| Waves and the station economy (counts, pacing, banners, prices, heals, refills) | `data/levels/<level>_waves.tres` |
| Level entry (name, scene, waves, music, ambience, menu camera, loading tips, unlock) | `data/levels/<level>.tres` |
| World entry (name, tagline, colours, levels, unlock) | `data/worlds/*.tres` |
| Account XP rules, mastery curve, challenges | `data/progression/` |
| Cosmetics | `data/cosmetics/<category>/*.tres` |
| Menu pages, HUD widgets, results sections | `data/ui/*.tres` |

The field meanings are documented in the scripts in `scripts/data/`.
**[docs/CONTENT_GUIDE.md](docs/CONTENT_GUIDE.md)** describes every extension point:
requirements and unlocks, cosmetics, progression, events, menu pages, HUD widgets,
results sections, enemy behaviours and projectiles, the weapon reload API, the level
contract and audio packs.

IDs such as `pulse_pistol` or `prize_pier` are **stable IDs** used by save files. Change
display names freely, but do not rename an `id` after players have saves.

## Adding another level

1. **Make the scene.** Write a generator like `tools/build_neon_skyline.gd` (or duplicate
   a level scene and rework it). The contract is in the content guide: a baked
   `NavigationRegion3D`, a `player_spawn` marker, `enemy_spawn` markers, a loadout
   station using `scripts/props/prize_kiosk.gd`, an exit portal and a `RunDirector` node.
2. **Make the waves.** Duplicate one of the `data/levels/*_waves.tres` files.
3. **Make the level entry.** Duplicate a `data/levels/<level>.tres`, set a new `id`,
   `scene_path`, `wave_set` and `requirement`.
4. **List it in a world.** Add it to a world's `levels`, or create a new
   `data/worlds/<world>.tres` with a `sort_order` and a `requirement`.

## Project layout

```
project.godot            Godot project (input map, autoloads, renderer)
data/                    Editable game data (see above)
scenes/
  levels/                One scene per level, written by the tools/build_*.gd generators
  player/, enemies/      First-person player; the shared zombie (variant from EnemyData)
  props/                 Loadout stations and portals for each world
  ui/                    main_menu, hud, pause_menu, results
scripts/
  autoload/   profile (save), game_data (folder scan), settings, events, unlocks,
              progression, mastery, wallet (Arcade Tokens), cosmetics, sfx, game (scene flow)
  data/       Resource classes (weapons, enemies, waves, levels, worlds, requirements,
              cosmetics, UI extensions)
  player/     player (movement, ADS, jump, slide), weapon_controller (shared combat),
              weapon_view (viewmodel and reload animations), weapon_cosmetics
  weapons/    loadout, fire-mode helpers, status effects, projectiles, beam/arc/rail
              visuals, per-weapon reload scripts, Arsenal page; sights/ (ADS rig, optics)
  enemies/    zombie.gd, EnemyBehaviour base, projectiles, behaviours/ per world
  run/        run_director (run state machine, waves, station economy), spawn planner,
              pacing director, wave twists, difficulty, score_keeper, level environments
  progression/  run tracker, contracts, Career page, HUD widget, results card
  economy/    token rules (sparks_* in code), shop catalog, token pickups, results
  onboarding/ welcome flow, Boot Camp tutorial, hints, coach marks
  cinematics/ the in-engine trailer (shots, stage, overlay, render entry point)
  cosmetics/  operators, kill effects, tracers, charms, player card, Locker support
  ui/         HUD, menus, startup screen, menu backdrop, loading screen, settings,
              results, Shop; kit/ (the UI component kit), ingame/ (HUD widgets)
  fx/         tracers, particle bursts, effect warm-up
  dev/        automated playtest bot and screenshot tool (inactive in normal play)
art/
  blender/    Blender sources: build_*.py scripts and the .blend files they write
  models/     Exported .glb models used by the game
  textures/   Generated skies and surfaces        shaders/  All game shaders
  fonts/      Lilita One and Baloo 2 (SIL Open Font License, licences included)
audio/        Synthesised sound effects (.wav) and music/ambience loops (.ogg)
tools/        Level generators, texture/UI/audio generators, audits, previewers
docs/         Content guide, economy, rounds, UI style, showreel
media/        The rendered trailer
references/   Art reference, in-game screenshot and the side-by-side comparison
.github/      The release workflow (builds and publishes the downloads)
```

Persistent state lives only in the save file, never in level scenes.

## Saves

Progress is stored in `user://profile.json` (versioned; version 1 saves are migrated):

- Linux: `~/.local/share/godot/app_userdata/What Lies Ahead/profile.json`
- Windows: `%APPDATA%\Godot\app_userdata\What Lies Ahead\profile.json`
- macOS: `~/Library/Application Support/Godot/app_userdata/What Lies Ahead/profile.json`

It holds account XP, per-weapon mastery, challenge progress, owned and equipped
cosmetics, the loadout, best wave, best score and completion per level, and settings. It
is written at every wave boundary, on defeat, on extraction, when you leave a run and
when you equip something. A missing file starts a fresh profile. An unreadable file is
set aside as `profile.json.unreadable-<date>` and a fresh profile is started.

## Art, audio and level pipelines

All art and audio in this repository is original and generated by the scripts below. The
only third-party assets are the two fonts (see *Third-party assets*).

**Models (Blender).** Each script in `art/blender/` builds its models from code, saves an
editable `.blend` next to itself and exports an engine-ready `.glb` to `art/models/`.
They were written for Blender 5.3 and run here through the `bpy` Python module
(`pip install bpy`, then `python art/blender/<script>.py`), or with
`blender --background --python art/blender/<script>.py`.

| Scripts | Builds |
| --- | --- |
| `build_props.py`, `build_kiosk.py`, `build_ferris_wheel.py` | Prize Pier props, kiosk, Ferris wheel |
| `build_weapons.py`, `build_weapons_arsenal.py` | The eight weapon viewmodels with arms |
| `build_zombie.py` | Shared zombie rig, the boardwalk cast and each world's Tourist/Lifeguard outfits (`zombie_<world>.glb`) |
| `zombie_kit.py`, `zombie_anim.py` | Shared zombie body and face kit; all zombie motion (IK gaits with planted feet, attacks, five deaths including a headshot pop, stagger, emerge). Every zombie builder calls `zombie_anim.bake()`, which also writes `art/models/<model>_clips.tres` (each clip's ground speed and event times) |
| `build_neon_*.py`, `build_aqua_*.py`, `build_dune_*.py`, `build_frost_*.py` | Each world's props, dressing, station, scenery and zombies |
| `build_mall_*.py`, `build_jungle_*.py`, `build_candy_*.py`, `build_lava_*.py`, `build_sky_*.py` | Worlds 6-10: each world's props, buildings, station and zombies (with `mall_common.py`, `jungle_common.py`, `candy_common.py`, `lava_common.py`, `sky_common.py`) |
| `build_world_portals.py` | The themed exit portals of Tidal Tunnels, Launch Pad 9 and Summit Lodge |
| `operator_kit.py`, `operator_anim.py`, `build_operators.py`, `operators_more.py` | The eighteen operators (shared body kit, clips such as Run, AimIdle, Fire, Victory and Wave, a `WeaponSocket` hand) |
| `weapon_kit.py` | Shared weapon parts and the sight contract (`SightMount`, `SightPoint`, `IronSight*`, `CharmPoint`) used by both weapon builders |
| `build_sights.py` | The optics (red dot, holo, prism, scope and the shop sights) |
| `build_cosmetics.py` | Charms and sticker decals |
| `build_menu_booth.py` | The carnival workbench booth (an earlier Arsenal backdrop; the model is kept) |
| `audit_weapons.py`, `operator_audit.py`, `zombie_audit.py` | Intersection checks (BVH overlap between parts that must not touch, across sampled animation frames) |

In the `.blend` files the *Source* collection holds the parts with live bevel
modifiers, and *Export* holds the baked meshes written to the `.glb`. Naming contracts
the game relies on (`Muzzle`, `SightPoint`, `CharmPoint`, animated part names, clip
names) are described at the top of `build_weapons.py` and `build_zombie.py`.
`art/blender/` has a `.gdignore`, so Godot does not try to import the `.blend` files.

**Textures and audio** (need numpy, Pillow and ffmpeg):

```bash
python tools/gen_textures.py                 # Prize Pier sky and deck
python tools/gen_textures_neon.py            # likewise _aqua, _dune, _frost, _jungle, _candy, _lava, _sky
python tools/gen_audio.py                    # core sounds and music
python tools/gen_audio.py neon aqua dune frost weapons progression cosmetics movement \
    economy ui rounds onboarding showreel mall jungle candy lava sky               # packs
python tools/gen_ui_textures.py              # the UI kit's 9-slice frames and icons
python tools/audio_mix_report.py             # every sound and loop as heard in game
python3 tools/sound_audit.py                 # measure every sound + spectrogram sheets (docs/SOUND_AUDIT.md)
python tools/audio_mix_report.py --mixdown neon_skyline out.wav   # 20 s listen-proxy
```

**Levels.** Each level has a generator in `tools/` (`build_prize_pier.gd`,
`build_neon_skyline.gd`, `build_tidal_tunnels.gd`, `build_launch_pad.gd`,
`build_summit_lodge.gd`, `build_midnight_mall.gd`, `build_lost_temple.gd`,
`build_candy_works.gd`, `build_lava_lagoon.gd`, `build_sky_harbor.gd`, and `build_boot_camp.gd` for the tutorial) that writes its scene
and bakes navigation. `tools/map_audit.gd` flood-fills everywhere the player can reach
(falls out of the world, stuck spots, wall snags, navmesh a zombie cannot fit) and
captures views with collision drawn over them. Run them **with a
renderer**, not `--headless`: the headless renderer keeps no MultiMesh instance data, so
repeated props (lights, railings, trees) would be saved empty.

```bash
xvfb-run -a godot --rendering-driver opengl3 --path . --script res://tools/build_neon_skyline.gd
```

(Drop `xvfb-run -a` on a desktop.) A generator **overwrites** its scene. If you prefer to
edit a scene by hand in the editor, stop running its generator (and re-bake navigation
from the `NavigationRegion3D` after moving collision).

**Key art.** After a level's look changes, re-render its still for the loading screen and
world card (`art/keyart/<level>.jpg`), then re-import:

```bash
xvfb-run -a godot --audio-driver Dummy --rendering-driver opengl3 --path . --resolution 1280x720 --script res://tools/capture_keyart.gd
```

**Audio mix.** Levels live in `audio/mix.tres`: each sound belongs to a category with a
gain and a bus, plus optional per-sound trims; `Sfx` applies it to every sound and a Master
limiter catches peaks. Music loops are mastered to one loudness, and each level
cross-fades in time to a more driving final-wave loop.

**Impact marks.** Shots leave marks on static scenery: scorched holes that cool from the
weapon's colour, pellet clusters, rail gouges, blast scorches, frost patches and arc
burns. They fade after 24 s (10 s on Low graphics) and are drawn in one draw call from a
pool of 128 (48 on Low); scenery is never changed. A collider opts out with the group
`no_impact_marks`; stand-in boxes, railings, glass, stairs, water and lava are skipped by
name (`ImpactMarks.SKIP_NAMES`).

**Performance.** Effects and one-shot sounds are reused from pools, and the level-start
warm-up draws every effect, projectile, muzzle-flash and status-effect material behind the
loading fade, so nothing compiles mid-fight. `tools/perf_probe.gd` measures frame time,
node and audio-player churn, draw calls and the warm-up (`--materials=1`); usage is at the
top of the file. Builds ship at full quality as GitHub Releases (no size budget): every
model has LODs and shadow meshes, world textures are lossless, music is Vorbis q6 (stereo
ambience q5) and sound effects import at 44.1 kHz.

**Checking assets.** `tools/preview_model.gd` prints a model's node tree, bounds and clips
and renders a contact sheet; see the comment at the top of the file.

## Automated playtests (developer tools)

Developers start with `CLAUDE.md` (the project guide): `bash tools/dev/setup.sh` installs
the tools, `python3 tools/dev/check.py` runs every check in parallel with one PASS/FAIL line
each, `tools/dev/clone.py` starts new weapons, levels and monsters from existing ones, and
`tools/dev/lanes.py` / `release.sh` run parallel updates and releases.

The game can play itself through the real input pipeline. These are how the build was
verified; they do nothing unless you pass the arguments after `--`.

```bash
# Full run with a bot on any level, then back to the menu (fast, no window)
godot --headless --fixed-fps 60 --path . -- --autoplay=clear --level=neon_skyline --weapon=ion_carbine --then=menu

godot --headless --fixed-fps 60 --path . -- --autoplay=defeat --then=retry   # lose, press Retry
godot --headless --fixed-fps 60 --path . -- --autoplay=clear --swap           # station swaps every break
godot --headless --fixed-fps 60 --path . -- --autoplay=clear --switch         # slot switching mid-reload
godot --headless --fixed-fps 60 --path . -- --autoplay=route                  # crowd routing test
godot --path . -- --autoplay=pause                                           # pause menu flow (needs a window)
godot --path . --resolution 1672x941 -- --shot=out.png                        # reference-angle screenshot
godot --path . -- --shot=menu.png --shot-scene=locker --shot-locker=avatar     # any menu page
godot --headless --fixed-fps 60 --path . -- --autoplay=clear --difficulty=hard  # any difficulty
godot --headless --fixed-fps 60 --path . -- --autoplay=clear --start-wave=4 --continue   # lose, continue from the checkpoint
godot --headless --fixed-fps 60 --path . -- --autoplay=tutorial --tutorial-runs=2        # Boot Camp twice (pays once)
GODOT=godot tools/render_showreel.sh                                         # render the trailer to media/
```

Other checks: `tools/ads_audit.gd` (every weapon × sight lines up), `tools/economy_probe.gd`
and `python3 tools/economy_model.py` (Arcade Tokens and level pacing), `tools/map_audit.gd`,
`scripts/dev/meta_pages_probe.gd` (Shop, Locker and Career flows), `tools/weapon_sheet.gd`
and `tools/weapon_charm_stress.gd` (weapon models and charms).

Add `--profile=/some/file.json` to keep test runs away from your real save. All options are
listed at the top of `scripts/dev/dev_driver.gd` and `scripts/dev/screenshot.gd`.

## Exporting a build

`export_presets.cfg` defines **Linux** and **Windows Desktop** presets. Install the export
templates (*Editor → Manage Export Templates*), then use *Project → Export*, or:

```bash
godot --headless --path . --export-release "Linux" build/linux/WhatLiesAhead.x86_64
godot --headless --path . --export-release "Windows Desktop" build/windows/WhatLiesAhead.exe
```

## Third-party assets

| Asset | Licence | Source |
| --- | --- | --- |
| Lilita One (font) | SIL Open Font License 1.1 (`art/fonts/LilitaOne-OFL.txt`) | Google Fonts, `github.com/google/fonts/tree/main/ofl/lilitaone` |
| Baloo 2 (font) | SIL Open Font License 1.1 (`art/fonts/Baloo2-OFL.txt`) | Google Fonts, `github.com/google/fonts/tree/main/ofl/baloo2` |

`references/boardwalk-breakout.png` is the art-direction reference supplied for the project;
it is not used by the game.

## Verification and known limits

What was run for this update, on a headless Linux container (4 vCPU, **no GPU**; rendering
used Mesa llvmpipe, a software rasteriser). The work was split across fourteen parallel
lanes (operators, weapons, aiming, zombies, two map lanes, economy, three UI lanes,
rounds, trailer, onboarding, performance), each verified on its own, then merged and
checked together:

- Project import with Godot 4.7.1: no script errors.
- **Bot clears on Standard after the final merge** (health left out of 100): Prize Pier
  with the Pulse Pistol 51 and the Scatter Blaster 47; Neon Skyline 57, Tidal Tunnels 42,
  Launch Pad 9 68 and Summit Lodge 15 with the Ion Carbine; every alpha boss and bounty
  taken. During the rounds work the difficulty grid cleared Casual 10/10, Standard 9/10
  and Hard 3/10 bot runs (Hard is meant to be hard; the bot never dodges).
- **Aiming**: `tools/ads_audit.gd` rendered all 73 weapon × sight combinations; every one
  passes (aim point within 0.2 px of the screen centre, nothing covering it).
- **Models**: intersection audits in Blender (BVH overlap between parts that must not
  touch, over sampled animation frames) for weapons, operators and zombies; charms
  stress-tested against every weapon; weapon models rebuilt from the merged scripts came
  out structurally identical to the committed ones.
- **Maps**: `tools/map_audit.gd` flood-fill on all five levels (falls out of the world,
  stuck spots, snags, navmesh) with the findings fixed; key art re-captured.
- **Boot Camp**: the bot completes it twice (pays 200 Arcade Tokens once, then nothing), skips
  it from the pause menu at three different steps back to the menu, and the first-run
  flow appears on a fresh save only.
- **Economy**: `tools/economy_model.py` and `tools/economy_probe.gd` (Arcade Tokens per run,
  level pacing, shop prices, save migration with back pay).
- **Performance**: `tools/perf_probe.gd` before/after: audio players created per second
  10–54 → about 0, node creation roughly halved while firing, a flat node count over a
  10-minute soak (589 kills, 0 orphans), and no material compiling for the first time
  after the loading fade (was 4).
- **Flows**: defeat → Continue from the checkpoint and Retry, clear → results → next world,
  the pause menu, the trailer and intro handing back to the menu, Shop, Locker and Career
  flows (`scripts/dev/meta_pages_probe.gd`).
- **Reviews**: two independent code reviews of the merged update; their findings
  (settings persistence, continued-run XP, results exit, shop price changes, toggle aim,
  bounty despawn, tutorial end state and reward, trailer sounds) were fixed.
- **Worlds 6-10** (latest update): each map was walked with rendered views from every
  structure and edge and checked with the flood-fill probe (no falls out of the world, no
  stuck spots, navmesh fits zombies); about 300 bot runs tuned the curve after Summit
  Lodge. Final check on Standard: Midnight Mall 2/2 (28, 39 hp), Lost Temple 2/2 (74, 66),
  Candy Works 1/2, Lava Lagoon 2/2 after easing its alpha (32, 48), Sky Harbor 1/2 (51),
  Prize Pier 66 hp. To stay under GitHub's 100 MiB file limit, models ship without
  automatic LODs (same draw calls; up to 0.63M triangles in the busiest view).
- **Export smoke test**: the exported Linux build played Launch Pad 9 from wave 6 through
  the alpha to the portal with the bot, showed the results and returned to the menu, and
  rendered the title screen on a virtual display. Zipped sizes: Linux 69 MiB, Windows
  78 MiB (were 88 and 98).

Not verified, or limited:

- **Real frame rate.** With no GPU here, the software rasteriser runs at a few frames per
  second. Draw calls (about 1,000–1,400) and triangles (150k–480k) per frame are modest,
  but smooth play is untested on real hardware.
- **Audio by ear.** Every sound and music loop is synthesised and was checked by
  measurement only (`tools/audio_mix_report.py`). Nobody has listened to the mix; expect
  to adjust volumes in `audio/mix.tres`.
- **Engine audio race.** Godot 4.7 can crash (signal 11 in `AudioServer::_mix_step`) when
  many short 3D sound players rewrite their bus routing while the mixer reads it. It hit
  about 1 bot run in 60 before the game started playing its high-rate feedback sounds
  flat; none of the 40 final runs crashed, but the underlying engine race remains.
- **Human playtesting.** Difficulty was tuned against a bot with near-perfect aim that never
  dodges projectiles. Results vary from run to run (the same level and weapon can finish
  on 20 or 60 health, and occasionally lose), and the later worlds are meant to be harder.
  Mouse feel, pacing and fairness still need a human pass.
- **Windows build** was exported but never run.
- **Draw calls** are about 1,250–1,800 per frame in the busiest views; merging more level
  props into MultiMeshes would be the next performance step on real hardware.
- **Operators** hold weapons in their right hand; on weapons with a high fore-end the
  support hand can float slightly (no runtime IK yet).
- **Trailer** frames were rendered with the software rasteriser at 1280x720, so the video
  is softer than the game on a real graphics card.
- Blender was driven through its Python module, so models were not touched up by hand.

Simplifications:

- Reload animations are code-driven keyframes on the viewmodel parts, not authored clips.
- UI layouts are built in code by their scripts rather than laid out as scene nodes.
- A zombie that gets wedged is moved back to an entrance by the stall failsafe; this is
  rare but can be seen if you are looking at it.
- Particles use a small script-driven system (`scripts/fx/fx_burst.gd`), because
  `CPUParticles3D` did not render with this renderer and driver; glows are additive halo
  quads for the same reason.
