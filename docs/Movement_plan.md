# Movement: what we learned and how he moves now

Written as a plan on December 25, 2026, and carried out the same day. Section 5 has the results.

## 1. What the big games do

**Documented**

| Game | What they said | Source |
|---|---|---|
| FF7 Remake | The next motion starts from the pose of the moment ("inertial interpolation"), so nothing snaps. | famitsu.com/news/202009/02205099.html |
| FF7 Remake | Feet follow the ground. They can also pin the feet and lower only the waist; the article shows this for the guard walk. | famitsu (above) |
| FF7 Remake | On slopes the trunk is corrected too ("balance"). | cgworld.jp/feature/202012-ffvll-02.html |
| FF7 Rebirth | "Foot Lock": a planted foot is pinned in the world, because sliding shows when a body turns (their example is a large enemy). The feet are put back before the head look is corrected, so the waist can move without sliding them. | gamemakers.jp/article/2024_09_05_77683 |
| FF7 Rebirth | Own motions for moving across height differences in the terrain; walk and run joined by blending. | cgworld.jp/article/202408-ff7reb-03.html |
| A modding guide (engine not named) | Stairs have two collision shapes: a plain slope for the body, the real steps for the feet. | wiki.nexusmods.com/index.php/Stairs_Documentation |

**Elden Ring: FromSoftware has published nothing we could find about its stairs or its running.** We know only that it has walk, run and sprint. Anything else would be a guess, so nothing below is called "the Elden Ring way".

**Bodies**: arms swing with the opposite leg; nearly straight in walking, bent at the elbow in running (Yegian 2019); they are driven by the shoulders and the turning trunk (Pontzer 2009).

## 2. What is wrong in our game (tests/flow_test.tscn)

| Complaint | Measured in v4 | Cause |
|---|---|---|
| Legs separate from the body on A, S, D | Feet up to 89 deg (A, D) and 180 deg (S) away from the pelvis, crossed by up to 0.6 m, hips drop to 0.55 m | Foot lock without a limit: the feet wait in the world while the body turns at once |
| Falls into a void between stairs | Pelvis goes the WRONG way by 0.14 to 0.28 m on every flight | Stones are 0.52 m deep but 0.78 m apart: soil shows between them, and the body follows the feet into it |
| (nobody could see it in our tests) | Feet drawn up to 3.5 cm off when walking and 9.8 cm when running | Frame order: he was posed first and moved afterwards, so the legs were one frame late |
| Bad pace | Pelvis jolts of 174 m/s2 walking and 428 running, on level ground. 174 and 214 steps a minute (people: about 115 to 130 and 165 to 180) | Hips are cut off hard by the leg length each frame; steps too short and too quick; speed starts and stops at full force |
| Right arm stiff | Hand is moved, arm follows. In the run the elbow never goes behind the back, stands out sideways, and the hand points forward like a handshake | No swing in shoulder or elbow |

## 3. What we change, and in which order

The hip curve and the step length carry everything else, so they come first. The arm comes last, as he asked.

1. **Walk and run.** He is moved first and posed afterwards, in the same frame. Speed eases in and out. The pelvis moves on a smooth curve; a leg that is too short lifts its heel instead of pulling the hips down. Walk **1.7 m/s, about 125 steps a minute** (0.82 m each; it was 2.1 m/s with 174). Run **5.0 m/s, about 170 steps**, with a real moment in the air. The road gets about 20 seconds longer on foot, which we tell him.
2. **Turning.** Steps are made in the body's own directions, so the legs are always under him. Foot lock stays, but on a leash: beyond it the foot pivots on its ball and he takes the next step sooner. The pelvis turns with a soft start and end, and still quickly.
3. **Stairs.** Rebuilt: every tread reaches under the next one, no soil between, all equally deep. Body, hips and camera ride on an even line over the steps; only the feet read the real treads. One tread a step walking, two running.
4. **Right arm.** The swing is made in the shoulder and the elbow, the hand follows a little late. Walking too: today it hangs away from the body like a cowboy's. The left hand stays on the scabbard.
5. **All together**, then the build.

## 4. When is it good? (tests/flow_test.tscn: the same order as in the game, even and uneven frames of 8 to 33 ms)

| | v4 | wanted |
|---|---|---|
| Pelvis jolt, walking / running | 31 / 146 m/s2 | under 8 / 25 |
| Bob, walking / running | 4.7 / 16.6 cm | 3 to 5 / 6 to 10 cm |
| Steps a minute | 174 / 221 | 115 to 135 / 160 to 185 |
| Change of pull when starting and stopping | 660 m/s3 | under 200 |
| Foot against pelvis | 180 deg | never over 45, under 35 for 90% of the time |
| Feet crossed | 61 cm | under 10 cm |
| Hips sink in a turn | 22 cm | at most 6 cm |
| Time to turn 90 / 180 deg | 0.23 / 0.5 s | at most 0.35 / 0.6 s |
| Whole stair: pelvis off the even line | 25 cm | under 3 cm |
| Whole stair: goes the wrong way | 37 cm | under 2 cm |
| Whole stair: camera against that line | 36 cm | under 14 cm in all, no wave |
| Right arm, running | swings 50 deg, elbow 5 cm behind the back, 58 deg out to the side | 55 to 95, over 20 cm, under 25 |
| Right arm | | forward with the left leg, thumb up, hand to chest height, no sudden stop, inside nothing |

Stairs are also tested stopping halfway, turning round halfway and at an angle. Numbers alone fooled us before, so every step is judged on film too: his side, his own camera, at most 0.05 s between pictures, with the hip and head curves drawn in. The old tests, the duel and the approved looks stay as they are.

## 5. Results

| | before | now |
|---|---|---|
| Pelvis jolt, walking / running | 31 / 146 m/s2 | 5 / 14 |
| Steps a minute, walking / running | 174 / 221 | 129 / 170 |
| Knee of the standing leg, walking | 35 to 44 deg (first new version) | 21 to 23 (standing still: 22) |
| Foot against pelvis in a turn | 180 deg | at most 45 |
| Feet crossed | 61 cm | at most 10 |
| Whole stair: pelvis off the even line | 25 cm | at most 3 |
| Whole stair: goes the wrong way | 37 cm | at most 2, the camera 0 |
| Right arm, running | elbow 5 cm behind the back, 58 deg out | 20 cm, 18 deg |
| Foot drawn away from its spot, real game | 3.5 / 9.8 cm | 0.1 / 1.7 |
| Biggest move of a foot in one picture when he walks / runs into a house | 50 / 60 cm (first new version) | 21 / 18 |

"Before" is v4 unless it says otherwise. Section 2 gives other pelvis jolts for v4 (174 and 428): there from picture to picture, here from a curve through five pictures.

## 6. Where it is

- `game/journey/journey.gd`: `_travel` (speed and turning ease in and out), `pose_him` (moved first, posed afterwards), `WALK`, `RUN`, `TURN`
- `game/journey/wayfarer.gd`: `_path`, `_roll` (a step), `LEASH` (how long a planted foot may lag), `_onto_a_step` (choosing a tread), `_adjust` (hips), `_swing_arm`
- `game/world/world.gd`: `height` for the feet, `slope` for body and camera
