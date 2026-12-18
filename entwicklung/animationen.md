# Übungs-Animationen (Gemini)

Ablauf: Niklas schreibt „nächster“ → Claude gibt den fertigen Prompt der nächsten offenen Übung (Reihenfolge unten). Niklas schickt das GIF im Chat (oder lädt es nach `entwicklung/gemini/<img>_v2.gif`) → `python3 entwicklung/gif2webp.py entwicklung/gemini/<img>_v2.gif gym-anim/<img>.webp 150`, `<img>` in `ANIM` eintragen, `GA_V` hochzählen, Status hier auf „fertig“ setzen. Zeigt ein GIF in die falsche Richtung (Kopf rechts / Blick nach links), mit `--flip` spiegeln.

## Grund-Prompt ({ex} und {mv} ersetzen)

```
Create a short seamless looping animated GIF of a fitness exercise: {ex}.

Movement: the person {mv}. Show one full repetition, smooth and fluid, about 2 seconds long, so that the last frame flows back into the first without a jump.

Person: a realistic-looking young athletic adult with natural human proportions, friendly neutral face. Always the same person and outfit in every animation: medium blue t-shirt, mid-gray shorts, gray sneakers, short brown hair. No white and no black clothing. The movement should clearly show how the exercise works; it does not need to be perfect in every medical detail.

Style: clean modern 2D illustration with soft shading and smooth outlines, like a premium fitness app. Same style, line weight and scale for every exercise.

Equipment: only what the exercise needs in medium gray or dark gray metal tones. Nothing white or very light.

Direction: the person always faces the right side of the image. Standing or sitting upright: face and chest point to the right. Lying or reclining on a bench or the floor: head on the left side, feet on the right side.

Camera: fixed side view, the whole body and all equipment fully visible and centered, nothing cut off at the edges, square 1:1 format, a little empty space around everything – also above the highest point of the movement (arms or weights overhead must stay fully inside the image).

Background: completely plain pure white (#FFFFFF), perfectly flat. No floor, no shadow under the person, no gradient, no vignette, no text, no logo, no watermark.
```

## Liste

| Nr | img | Übung | Status | {ex} | {mv} |
|---|---|---|---|---|---|
| 0 | Barbell_Squat | Kniebeugen | fertig (18.12.2026) | barbell back squat | – |
| 1 | Pullups | Klimmzüge | fertig (18.12.2026) | pull-up | hangs from the bar with straight arms and feet off the ground, knees slightly bent and crossed behind, then pulls the body up until the chin is above the bar, then lowers back down to a full hang. The feet never touch the floor |
| 2 | Barbell_Bench_Press_-_Medium_Grip | Bankdrücken | fertig (18.12.2026) | barbell bench press | lies on a flat bench, lowers the barbell slowly to the middle of the chest, then presses it up until the arms are straight |
| 3 | Barbell_Incline_Bench_Press_-_Medium_Grip | Schrägbankdrücken | fertig (18.12.2026, gespiegelt mit --flip) | incline barbell bench press | lies on a bench tilted about 30 degrees, lowers the barbell to the upper chest, then presses it up until the arms are straight |
| 4 | Butterfly | Butterfly | fertig (18.12.2026) | butterfly machine chest fly | sits upright in a butterfly (pec deck) machine, arms open to the sides, then brings the handles together in front of the chest and opens them slowly again |
| 5 | Dumbbell_Bench_Press | Kurzhantel-Bankdrücken | fertig (18.12.2026) | dumbbell bench press | lies on a flat bench with a dumbbell in each hand, lowers them to the sides of the chest, then presses them up until the arms are straight |
| 6 | Dumbbell_Flyes | Kurzhantel-Flys | fertig (18.12.2026) | dumbbell chest fly | lies on a flat bench with dumbbells above the chest, opens the arms wide in an arc with slightly bent elbows, then brings them back together above the chest |
| 7 | Cable_Crossover | Kabelzug-Crossover | fertig (18.12.2026) | cable crossover | stands between two cable towers with a handle in each hand, arms open, then pulls the handles down and together in front of the hips, then opens them slowly again |
| 8 | Dips_-_Chest_Version | Dips (Brust) | fertig (18.12.2026) | chest dips on parallel bars | supports the body on parallel bars with straight arms, leans the upper body slightly forward, lowers the body by bending the elbows, then pushes back up |
| 9 | Pushups | Liegestütze | fertig (18.12.2026) | push-up | holds a straight plank on the hands, lowers the chest almost to the floor by bending the elbows, then pushes back up |
| 10 | Wide-Grip_Lat_Pulldown | Latziehen | fertig (18.12.2026) | wide-grip lat pulldown | sits at a lat pulldown machine holding the wide bar overhead, pulls the bar down to the upper chest, then lets it rise slowly again |
| 11 | Seated_Cable_Rows | Rudern am Kabel | fertig (18.12.2026) | seated cable row | sits at a low cable machine with feet on the platform, pulls the handle towards the belly while squeezing the shoulder blades, then extends the arms again |
| 12 | Bent_Over_Barbell_Row | Langhantelrudern | fertig (18.12.2026) | bent-over barbell row | stands bent forward at the hips with a straight back, pulls the barbell up to the lower chest, then lowers it again |
| 13 | One-Arm_Dumbbell_Row | Kurzhantelrudern einarmig | fertig (18.12.2026) | one-arm dumbbell row | supports one knee and one hand on a bench, pulls a dumbbell with the other arm up to the side of the body, then lowers it again |
| 14 | Barbell_Deadlift | Kreuzheben | fertig (18.12.2026) | barbell deadlift | stands behind a barbell on the floor, bends down with a straight back, grips it and stands up tall, then lowers it back to the floor |
| 15 | Hyperextensions_Back_Extensions | Hyperextensions | fertig (18.12.2026) | back extension on a hyperextension bench | lies face down on a back extension bench with the hips on the pad, lowers the upper body forward, then raises it until the body is straight |
| 16 | Barbell_Shoulder_Press | Schulterdrücken (Langhantel) | fertig (18.12.2026) | standing barbell overhead press | stands upright holding a barbell at shoulder height, presses it straight overhead until the arms are straight, then lowers it back to the shoulders |
| 17 | Dumbbell_Shoulder_Press | Schulterdrücken (Kurzhantel) | fertig (18.12.2026) | seated dumbbell shoulder press | sits on a bench with back support, presses two dumbbells from shoulder height up overhead, then lowers them again |
| 18 | Side_Lateral_Raise | Seitheben | offen – als Nächstes, Ansicht von VORNE, „TWO SEPARATE DUMBBELLS“ | dumbbell lateral raise | stands upright with a dumbbell in each hand, raises the arms out to the sides up to shoulder height, then lowers them slowly |
| 19 | Front_Dumbbell_Raise | Frontheben | offen | dumbbell front raise | stands upright with dumbbells in front of the thighs, raises the arms straight forward up to shoulder height, then lowers them slowly |
| 20 | Face_Pull | Face Pulls | offen | cable face pull | stands at a cable tower with a rope at face height, pulls the rope towards the face while the elbows go out and back, then extends the arms again |
| 21 | Reverse_Flyes | Reverse Flys | offen | bent-over dumbbell reverse fly | stands bent forward at the hips with dumbbells hanging down, raises the arms out to the sides, then lowers them slowly |
| 22 | Arnold_Dumbbell_Press | Arnold Press | offen | Arnold dumbbell press | sits on a bench with dumbbells in front of the shoulders, palms facing the body, rotates the palms outward while pressing the dumbbells overhead, then reverses the movement |
| 23 | Upright_Barbell_Row | Aufrechtes Rudern | offen | upright barbell row | stands upright with a barbell in front of the thighs, pulls it up close to the body to chest height with the elbows going out, then lowers it again |
| 24 | Barbell_Curl | Langhantelcurls | offen | standing barbell biceps curl | stands upright holding a barbell with palms up, curls it up to the chest by bending the elbows, then lowers it slowly |
| 25 | Dumbbell_Bicep_Curl | Kurzhantelcurls | offen | standing dumbbell biceps curl | stands upright with a dumbbell in each hand, curls both dumbbells up to the shoulders, then lowers them slowly |
| 26 | Hammer_Curls | Hammercurls | offen | dumbbell hammer curl | stands upright with dumbbells held like hammers (palms facing each other), curls them up to the shoulders, then lowers them slowly |
| 27 | Concentration_Curls | Konzentrationscurls | offen | seated concentration curl | sits on a bench with the elbow resting against the inner thigh, curls one dumbbell up to the shoulder, then lowers it slowly |
| 28 | Preacher_Curl | Scottcurls | offen | preacher curl | sits at a preacher curl bench with the upper arms on the pad, curls an EZ bar up, then lowers it slowly until the arms are almost straight |
| 29 | Standing_Biceps_Cable_Curl | Kabelcurls | offen | standing cable biceps curl | stands in front of a low cable with a straight bar, curls the bar up to the chest, then lowers it slowly |
| 30 | Triceps_Pushdown | Trizepsdrücken am Kabel | offen | cable triceps pushdown with straight bar | stands at a high cable with elbows close to the body, pushes the bar down until the arms are straight, then lets it rise to chest height |
| 31 | Triceps_Pushdown_-_Rope_Attachment | Trizepsdrücken mit Seil | offen | cable triceps pushdown with rope | stands at a high cable holding a rope, elbows close to the body, pushes the rope down and spreads the ends at the bottom, then lets it rise again |
| 32 | Lying_Triceps_Press | French Press | offen | lying EZ-bar triceps extension (skull crusher) | lies on a flat bench holding an EZ bar above the chest, bends only the elbows to lower the bar towards the forehead, then extends the arms again |
| 33 | Cable_Rope_Overhead_Triceps_Extension | Überkopf-Trizepsdrücken | offen | overhead cable triceps extension with rope | stands facing away from a cable tower, holds the rope behind the head, extends the arms forward and up overhead, then bends the elbows again |
| 34 | Dips_-_Triceps_Version | Dips (Trizeps) | offen | triceps dips on parallel bars | supports the body upright on parallel bars, lowers the body by bending the elbows close to the body, then pushes back up until the arms are straight |
| 35 | Close-Grip_Barbell_Bench_Press | Enges Bankdrücken | offen | close-grip barbell bench press | lies on a flat bench with hands shoulder-width on the barbell, lowers it to the lower chest with elbows close to the body, then presses it up |
| 36 | Tricep_Dumbbell_Kickback | Kickbacks | offen | dumbbell triceps kickback | bends forward with one knee and hand on a bench, upper arm parallel to the floor, extends the forearm backwards until the arm is straight, then bends it again |
| 37 | Crunches | Crunches | offen | floor crunch | lies on the back with knees bent and hands at the temples, curls the shoulders up off the floor, then lowers them again |
| 38 | Plank | Plank | offen | forearm plank | holds a straight plank on the forearms and toes, calm breathing with a slight natural body movement, the body stays in one straight line |
| 39 | Hanging_Leg_Raise | Hängendes Beinheben | offen | hanging leg raise | hangs from a pull-up bar with straight arms, raises the straight legs forward up to hip height, then lowers them slowly |
| 40 | Russian_Twist | Russian Twists | offen | Russian twist | sits on the floor leaning back with the feet slightly lifted, holds a weight plate and turns the upper body from side to side |
| 41 | Ab_Roller | Ab-Roller | offen | ab wheel rollout | kneels on a mat holding an ab wheel, rolls it forward until the body is almost straight, then rolls back to the knees |
| 42 | Cable_Crunch | Kabel-Crunches | offen | kneeling cable crunch | kneels in front of a high cable holding the rope beside the head, curls the upper body down towards the knees, then comes back up |
| 43 | Front_Barbell_Squat | Frontkniebeugen | offen | barbell front squat | holds a barbell on the front of the shoulders with elbows high, squats down until the thighs are parallel to the floor, then stands back up |
| 44 | Leg_Press | Beinpresse | offen | leg press machine | sits in a 45-degree leg press with the feet on the platform, bends the knees to lower the platform, then pushes it back up |
| 45 | Leg_Extensions | Beinstrecker | offen | leg extension machine | sits in a leg extension machine, straightens the knees to lift the pad up, then lowers it slowly |
| 46 | Dumbbell_Lunges | Ausfallschritte | offen | dumbbell lunge | stands with a dumbbell in each hand, takes a big step forward and lowers the back knee towards the floor, then pushes back to standing |
| 47 | Split_Squat_with_Dumbbells | Bulgarian Split Squats | offen | Bulgarian split squat with dumbbells | stands with the back foot on a bench and dumbbells in the hands, lowers the body by bending the front knee, then pushes back up |
| 48 | Barbell_Hack_Squat | Hackenschmidt-Kniebeugen | offen | hack squat machine | stands in a hack squat machine with the shoulders under the pads, squats down, then pushes back up |
| 49 | Lying_Leg_Curls | Beinbeuger liegend | offen | lying leg curl machine | lies face down on a leg curl machine, bends the knees to bring the pad towards the buttocks, then lowers it slowly |
| 50 | Seated_Leg_Curl | Beinbeuger sitzend | offen | seated leg curl machine | sits in a seated leg curl machine, pushes the pad down and back by bending the knees, then lets it return slowly |
| 51 | Romanian_Deadlift | Rumänisches Kreuzheben | offen | Romanian deadlift | stands holding a barbell in front of the thighs, pushes the hips back and lowers the bar along the legs with a straight back and slightly bent knees, then stands up again |
| 52 | Barbell_Hip_Thrust | Hip Thrusts | offen | barbell hip thrust | sits on the floor with the upper back against a bench and a padded barbell over the hips, lifts the hips until the body is straight from knees to shoulders, then lowers them |
| 53 | Barbell_Glute_Bridge | Glute Bridge | offen | glute bridge | lies on the back on a mat with knees bent, lifts the hips until the body is straight from knees to shoulders, then lowers them |
| 54 | Glute_Kickback | Glute Kickbacks | offen | cable glute kickback | stands at a low cable with the strap on one ankle, kicks the straight leg backwards, then brings it forward again |
| 55 | Thigh_Abductor | Abduktoren-Maschine | offen | hip abductor machine | sits in an abductor machine with the pads on the outside of the knees, pushes the legs apart, then lets them come together slowly |
| 56 | Standing_Calf_Raises | Wadenheben stehend | offen | standing calf raise | stands with the balls of the feet on a step, rises high onto the toes, then lowers the heels below the step |
| 57 | Barbell_Seated_Calf_Raise | Wadenheben sitzend | offen | seated calf raise machine | sits in a seated calf raise machine with the pad on the knees, lifts the heels as high as possible, then lowers them |
| 58 | Calf_Press_On_The_Leg_Press_Machine | Wadenheben an der Beinpresse | offen | calf press on the leg press | sits in a leg press with straight legs and only the balls of the feet on the platform, pushes the platform with the toes, then lets the heels come back |
| 59 | Palms-Up_Barbell_Wrist_Curl_Over_A_Bench | Handgelenk-Curls | offen | seated barbell wrist curl | sits with the forearms resting on the thighs, palms up, curls a light barbell up by bending only the wrists, then lowers it |
| 60 | Farmers_Walk | Farmer's Walk | offen | farmer's walk | walks upright with a heavy dumbbell in each hand, arms straight down, shoulders back, a few steady steps in place |
| 61 | Reverse_Barbell_Curl | Reverse Curls | offen | reverse-grip barbell curl | stands upright holding a barbell with palms down, curls it up to the chest, then lowers it slowly |
| 62 | Running_Treadmill | Laufband | offen | running on a treadmill | runs at an easy steady pace on a treadmill, natural arm swing |
| 63 | Bicycling_Stationary | Fahrrad | offen | stationary bike | rides an indoor exercise bike at a steady pace |
| 64 | Elliptical_Trainer | Crosstrainer | offen | elliptical trainer | moves smoothly on an elliptical cross trainer, arms pushing and pulling the handles |
| 65 | Rowing_Stationary | Rudergerät | offen | indoor rowing machine | rows on an indoor rowing machine: pushes with the legs, then pulls the handle to the belly, then returns |
| 66 | Stairmaster | Treppensteiger | offen | stair climber machine | climbs steadily on a stair climber machine |
| 67 | Rope_Jumping | Seilspringen | offen | jump rope | jumps rope with small quick jumps |
