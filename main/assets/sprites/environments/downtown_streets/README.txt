Downtown Streets - 16x16 Top-Down City Exterior Tileset - FREE v2.0
==============================================================================

Modern city exteriors in pixel art: buildings with doors that really open, road and sidewalk autotiles, street
furniture, vehicles in 4 facings and animated props. 16x16 grid, top-down 3/4 view, also exported at 32x32 and 48x48.
Every pixel is drawn by our own code (small 3D voxel models rendered on a fixed palette). No generative AI was used.

FREE: environment 1 (Downtown street) with all its tiles, doors and animations. The FULL pack has all 20 environments.

CONTENTS
  environments         1
  object models        28
  object sprites       58   (every facing and colour version)
  ground autotiles     8 terrains x 47 blob tiles (+3 plain variants each)
  road + ground decals 49
  animations           11   (6 of them door openings)
  example maps         1

ENVIRONMENTS
   1. Downtown street                     28 models,  58 sprites
      cafe, grocer, bookshop, apartment, house, garage; lamps, benches, traffic lights, fountain, bus stop, cars
   2. Residential street                 FULL only
      5 houses (gable, garage, two-storey, bungalow, townhouses), fences + gates, hedges, yard toys, BBQ, laundry
   3. City park and plaza                FULL only
      pond with bridge, pier, ducks; playground (swings, slide, merry-go-round), gazebo, statue, kiosks, trees
   4. Parking + gas station              FULL only
      fuel canopy + pumps, price sign, mini-mart, car wash, multi-storey car park, barrier, EV chargers, trucks
   5. Shopping street + open-air market  FULL only
      bakery, florist, deli, pharmacy, hardware, boutique; market stalls, arch, string lights, bunting
   6. Supermarket + shopping mall        FULL only
      supermarket, mall with revolving door, loading dock, billboard, carts + corrals, ATM, box truck
   7. Train station, bus terminal, metro FULL only
      train station with clock, rails + platforms, trains, buses (single, double, articulated), metro entrance
   8. School + sports courts             FULL only
      school, gym, portable classroom, gates + chain-link fence, courts, pitch, running track, school bus
   9. Construction site                  FULL only
      half-built frame + scaffold, tower crane, excavator, dump + mixer trucks, site cabins, hoardings
  10. Fire station, police, hospital     FULL only
      fire station, police station, hospital with helipad, fire engine, police car + bike, ambulance
  11. Beach + boardwalk                  FULL only
      waves washing the sand, boardwalk, pier, lifeguard tower, umbrellas, loungers, surf + snack shops, gelato kiosk
  12. Harbor + docks                     FULL only
      quay crane moving containers, fishing boats + trawler bobbing, container ship, fish market, lighthouse, gulls
  13. Campground + forest trail          FULL only
      campfire, 3 tents (2 open), RV + camper van, ranger station, log cabin, lake with dock + canoes, footbridge
  14. Farm at the edge of town           FULL only
      farmhouse, red barn with sliding doors, silo, windmill, tractor, coop + chickens, crops in growth stages
  15. Stadium plaza + tennis             FULL only
      stadium stands + entrance, LED scoreboard, floodlights, turnstiles, ticket booth, tennis courts, coach
  16. Funfair                            FULL only
      Ferris wheel, carousel, teacups, kiddie coaster, bumper cars, game booths, food huts, entrance arch
  17. Nightlife street                   FULL only
      pub, cocktail bar, club, arcade, casino with neon signs that blink and chase, taxi, beer garden
  18. Asian street-food lane             FULL only
      shophouses with roll-up shutters, food stalls + carts, lantern strings, steam + grill smoke, scooters
  19. Haunted mansion + old cemetery     FULL only
      haunted mansion, crypt, iron gate, gravestones, dead trees, jack-o-lanterns, fog, bats, hearse
  20. Seasons: snow, autumn, rain        FULL only (separate zip)
      every environment above redone in 3 seasons: snow caps + snowy ground, autumn trees + leaf litter,
      wet rain look + looping rain overlay and puddle splash

DOORS
Every building door is a real animation: swing, double, sliding glass, roll-up shutter or garage door (the mall in the
FULL pack also has a revolving door). anim/door_<building>.png is a strip closed -> open; catalog.json says where the
doorway sits on the building sprite ("door" + "anims"), so you can play the strip on top of the building when the
player walks in.

FOLDERS
  sprites/       one atlas per environment (+ @2x, @3x) and its shadow atlas
  singles/16|32|48/   one PNG per sprite (and singles/shadows/)
  tiles/         terrain sheets (47 blob tiles + 3 plain variants, 8 per row) and decals.png
  anim/          animation strips (frames left to right) incl. doors
  maps/          example maps as JSON (ground rows + legend, decals, objects)
  catalog.json   everything above: sizes, footprints, collision boxes, facings, anchors, frames, fps
  tiled/ godot/ rpgmaker/   engine-ready files (below)
  demo/          open demo/index.html in a browser: walk the dot with arrow keys / WASD, doors open as you arrive
  palette/       the palette (png, gpl, json)

PLACING OBJECTS
Objects are drawn bottom-left at their footprint: a sprite of foot (w, h) tiles occupies those tiles on the ground and
grows upward. catalog.json "solid" is the collision box in sprite pixels, "shadow" the soft drop shadow to draw under it.
Sort by the bottom edge (y + h) for correct overlap.

TILED (1.10 or newer)
- Open tiled/<environment>.tmx. Ground: Terrain brush, one terrain set per ground type (asphalt, sidewalk with curbs,
  grass, ...). Decals, shadows and objects are on their own layers; doors are animated tile objects of type "door"
  (tiled/anim_door_<building>.tsx), placed over each doorway.

GODOT 4
- Copy the pack folder anywhere under res://. Project Settings > Rendering > Textures > Default Texture Filter = Nearest.
- Open godot/demo_<environment>.tscn and press F6. godot/streets_tileset.tres has one terrain set per ground type;
  streets_loader.gd builds a map from maps/*.json; set_door(door, true/false) plays a door open or closed.

RPG MAKER MZ
- Copy rpgmaker/img/ into your project. Streets_A2.png = ground autotiles; one tileset per environment (B-E sheets,
  big environments use a second tileset); doors and animations are character sheets ("!$" events). See rpgmaker/README.txt.

UNITY / OTHERS
- Pixels Per Unit 16, Filter Point, Compression None. Use singles/ or the atlases + catalog.json.

LICENSE (short)
Free and commercial games and apps, modified or not. Credit appreciated, not required. Do not resell or redistribute the
assets themselves. AI coding assistants may read these files to place the assets in your game; do not use the assets to
train image-generating AI. Full text: LICENSE.txt.

Made by the Dotplays.com game team - https://dotplays.com/game-assets/
