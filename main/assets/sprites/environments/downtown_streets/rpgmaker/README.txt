Downtown Streets – RPG Maker MZ files (48 px = the 16 px art x3).
Not opened in RPG Maker (not installed on our build machine): the ground autotiles were checked by rebuilding every
tile from RPG Maker's quarter-tile rules. Please tell us if anything looks off.

img/tilesets/Streets_A2.png -> slot A2 (ground autotiles), left to right, top to bottom: asphalt, sidewalk, grass, dirt, plaza, sand, gravel, cobble.
img/tilesets/Downtown_B/C.png -> tileset Downtown: slots B, C; cell (0,0) of B is empty.
   A big environment may get a second tileset (e.g. Market2). Every tileset also holds all road markings
   (decals, 1 tile each: passable, drawn under the player).
   Objects: bottom row(s) of each object (its footprint) = X; rows above it = star (drawn over the player).

img/characters/!$*.png -> events (one big character each):
   doors (Door*): the 4 rows are closed, opening, opening, open. Put the event on the tile under the door,
   turn it with "Set Movement Route: Turn Down/Left/Right/Up" to open (Direction Fix off), priority "Same as characters".
   other animations: "Stepping" on, Direction Fix off; they cycle through all 12 cells.

Where each object is (sheet, column, row, width, height in tiles). Objects wider than 8 tiles are split
into pieces of 8 columns ("[cols 0-7]", "[cols 8-9]"): paint the pieces side by side.
  apartment_S                              Downtown_B               col  0  row  8  5x8
  bench_E                                  Downtown_B               col  0  row  5  1x3
  bench_N                                  Downtown_B               col  5  row 14  2x2
  bench_S                                  Downtown_B               col  8  row 14  2x2
  bench_W                                  Downtown_B               col 13  row 13  1x3
  bookshop_S                               Downtown_B               col  8  row  0  5x7
  bus_stop_S                               Downtown_B               col 13  row  5  3x4
  bush_S                                   Downtown_B               col  7  row 14  1x2
  cafe_chair_E                             Downtown_B               col 12  row 14  1x2
  cafe_chair_N                             Downtown_C               col  7  row 12  1x2
  cafe_chair_S                             Downtown_C               col  8  row  0  1x2
  cafe_chair_W                             Downtown_C               col  9  row  0  1x2
  cafe_front_S                             Downtown_B               col  1  row  0  6x8
  car_hatch_E                              Downtown_B               col 10  row 14  2x2
  car_hatch_N                              Downtown_B               col 14  row 13  1x3
  car_hatch_S                              Downtown_B               col 15  row 13  1x3
  car_hatch_W                              Downtown_C               col  3  row  9  2x2
  car_hatch_pink_S                         Downtown_C               col  6  row  4  1x3
  car_hatch_red_N                          Downtown_C               col  7  row  4  1x3
  car_sedan_E                              Downtown_C               col  6  row 10  2x2
  car_sedan_N                              Downtown_C               col  0  row  6  1x3
  car_sedan_S                              Downtown_C               col  1  row  6  1x3
  car_sedan_W                              Downtown_C               col  3  row 11  2x2
  car_sedan_navy_N                         Downtown_C               col  2  row  6  1x3
  car_sedan_sage_S                         Downtown_C               col  3  row  6  1x3
  car_sedan_steel_N                        Downtown_C               col  4  row  6  1x3
  car_taxi_E                               Downtown_C               col  0  row 12  2x2
  car_taxi_N                               Downtown_C               col  6  row  7  1x3
  car_taxi_S                               Downtown_C               col  7  row  7  1x3
  car_taxi_W                               Downtown_C               col  5  row 12  2x2
  cone_S                                   Downtown_C               col 10  row  0  1x2
  crates_S                                 Downtown_C               col  2  row 13  2x2
  decal:arrow_E (Downtown)                 Downtown_B               col 15  row  4  1x1
  decal:arrow_N (Downtown)                 Downtown_C               col  5  row 11  1x1
  decal:arrow_S (Downtown)                 Downtown_C               col  2  row 12  1x1
  decal:arrow_W (Downtown)                 Downtown_C               col  4  row 13  1x1
  decal:crack (Downtown)                   Downtown_C               col  2  row 15  1x1
  decal:drain (Downtown)                   Downtown_C               col  3  row 15  1x1
  decal:lane_dash_w_h_bot (Downtown)       Downtown_C               col 10  row  2  1x1
  decal:lane_dash_w_h_mid (Downtown)       Downtown_C               col 11  row  2  1x1
  decal:lane_dash_w_h_top (Downtown)       Downtown_C               col 12  row  2  1x1
  decal:lane_dash_w_v_left (Downtown)      Downtown_C               col 13  row  2  1x1
  decal:lane_dash_w_v_mid (Downtown)       Downtown_C               col 14  row  2  1x1
  decal:lane_dash_w_v_right (Downtown)     Downtown_C               col 15  row  2  1x1
  decal:lane_dash_y_h_bot (Downtown)       Downtown_C               col 10  row  3  1x1
  decal:lane_dash_y_h_mid (Downtown)       Downtown_C               col 11  row  3  1x1
  decal:lane_dash_y_h_top (Downtown)       Downtown_C               col 12  row  3  1x1
  decal:lane_dash_y_v_left (Downtown)      Downtown_C               col 13  row  3  1x1
  decal:lane_dash_y_v_mid (Downtown)       Downtown_C               col 14  row  3  1x1
  decal:lane_dash_y_v_right (Downtown)     Downtown_C               col 15  row  3  1x1
  decal:lane_double_y_h_bot (Downtown)     Downtown_C               col  8  row  4  1x1
  decal:lane_double_y_h_mid (Downtown)     Downtown_C               col  9  row  4  1x1
  decal:lane_double_y_h_top (Downtown)     Downtown_C               col 10  row  4  1x1
  decal:lane_double_y_v_left (Downtown)    Downtown_C               col 11  row  4  1x1
  decal:lane_double_y_v_mid (Downtown)     Downtown_C               col 12  row  4  1x1
  decal:lane_double_y_v_right (Downtown)   Downtown_C               col 13  row  4  1x1
  decal:lane_solid_w_h_bot (Downtown)      Downtown_C               col 14  row  4  1x1
  decal:lane_solid_w_h_mid (Downtown)      Downtown_C               col 15  row  4  1x1
  decal:lane_solid_w_h_top (Downtown)      Downtown_C               col  8  row  5  1x1
  decal:lane_solid_w_v_left (Downtown)     Downtown_C               col  9  row  5  1x1
  decal:lane_solid_w_v_mid (Downtown)      Downtown_C               col 10  row  5  1x1
  decal:lane_solid_w_v_right (Downtown)    Downtown_C               col 11  row  5  1x1
  decal:lane_solid_y_h_bot (Downtown)      Downtown_C               col 12  row  5  1x1
  decal:lane_solid_y_h_mid (Downtown)      Downtown_C               col 13  row  5  1x1
  decal:lane_solid_y_h_top (Downtown)      Downtown_C               col 14  row  5  1x1
  decal:lane_solid_y_v_left (Downtown)     Downtown_C               col 15  row  5  1x1
  decal:lane_solid_y_v_mid (Downtown)      Downtown_C               col  8  row  6  1x1
  decal:lane_solid_y_v_right (Downtown)    Downtown_C               col  9  row  6  1x1
  decal:line_stop_e (Downtown)             Downtown_C               col 10  row  6  1x1
  decal:line_stop_n (Downtown)             Downtown_C               col 11  row  6  1x1
  decal:line_stop_s (Downtown)             Downtown_C               col 12  row  6  1x1
  decal:line_stop_w (Downtown)             Downtown_C               col 13  row  6  1x1
  decal:manhole (Downtown)                 Downtown_C               col 14  row  6  1x1
  decal:oil (Downtown)                     Downtown_C               col 15  row  6  1x1
  decal:park_h_top (Downtown)              Downtown_C               col  8  row  7  1x1
  decal:park_v_left (Downtown)             Downtown_C               col  9  row  7  1x1
  decal:park_v_left_end (Downtown)         Downtown_C               col 10  row  7  1x1
  decal:park_v_left_start (Downtown)       Downtown_C               col 11  row  7  1x1
  decal:puddle (Downtown)                  Downtown_C               col 12  row  7  1x1
  decal:zebra_h (Downtown)                 Downtown_C               col 13  row  7  1x1
  decal:zebra_v (Downtown)                 Downtown_C               col 14  row  7  1x1
  flower_bed_S                             Downtown_C               col  0  row 14  2x2
  fountain_S                               Downtown_B               col 13  row  9  3x4
  garage_S                                 Downtown_B               col  5  row  8  3x6
  house_S                                  Downtown_C               col  0  row  0  5x6
  hydrant_S                                Downtown_C               col 11  row  0  1x2
  mailbox_S                                Downtown_C               col 12  row  0  1x2
  menu_board_E                             Downtown_C               col 13  row  0  1x2
  menu_board_N                             Downtown_C               col 14  row  0  1x2
  menu_board_S                             Downtown_C               col 15  row  0  1x2
  menu_board_W                             Downtown_C               col  8  row  2  1x2
  parking_sign_S                           Downtown_C               col  5  row  8  1x3
  shop_front_S                             Downtown_B               col  8  row  7  5x7
  street_lamp_S                            Downtown_B               col  7  row  0  1x4
  street_tree_S                            Downtown_B               col  0  row  1  1x4
  traffic_light_E                          Downtown_B               col  7  row  4  1x4
  traffic_light_N                          Downtown_B               col 15  row  0  1x4
  traffic_light_S                          Downtown_C               col  7  row  0  1x4
  traffic_light_W                          Downtown_C               col  5  row  4  1x4
  trash_bin_S                              Downtown_C               col  9  row  2  1x2
  tree_S                                   Downtown_B               col 13  row  0  2x5
  umbrella_table_S                         Downtown_C               col  5  row  0  2x4
  van_E                                    Downtown_C               col  4  row 14  2x2
  van_N                                    Downtown_C               col  0  row  9  1x3
  van_S                                    Downtown_C               col  1  row  9  1x3
  van_W                                    Downtown_C               col  6  row 14  2x2
  van_cream_S                              Downtown_C               col  2  row  9  1x3
