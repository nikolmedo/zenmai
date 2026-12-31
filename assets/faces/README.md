# Faces of the six of the story

A PNG here replaces the face the code draws for one of the six of the story:
`tobi.png`, `sora.png`, `luna.png`, `rin.png`, `pipo.png` and `hero.png`.

The ones here are painted by `tools/paint_faces.gd`, from a table of measures with one row a face. To change one,
change its row and paint it again:

    tools/godot.sh --headless --path . --script res://tools/paint_faces.gd -- rin
    tools/godot.sh --headless --path . --import

A face can also be painted by hand:

1. Write the drawn faces out: `tools/godot.sh --headless --path . --script res://tools/face_templates.gd`.
   In `artifacts/faces/`, `<name>.png` is the layer to paint on and `<name>_guide.png` a layer to look at
   (the edge of the head, the lines of the eyes, nose and mouth).
2. Paint, and export only the face layer: square, a clear ground, 1024 px (larger is brought down to 1024).
   The skin is not painted: it shows through whatever is clear.
3. Save it here under its name, then `tools/godot.sh --headless --path . --import` (or open the editor once) and
   commit the `.png` with its `.png.import`.
4. Look at it: `HIDE=1 LIMIT=500 tools/shot.sh res://tools/preview_actors.gd -- heroes_faces_0 heroes_faces_1 heroes`
   → `artifacts/actors_heroes_faces_0.png` and the others.

The picture lies flat on the front of the head, 0.25 m wide and 0.295 m high with the chin at the bottom: it is
seen a little higher than it is painted (`HumanFace.TALL`), so a round iris is painted as a flat oval. The lid closes
over what is within `HumanFace.LIDS` of the middle of an eye, and brows are painted above that. The cheeks turn away
toward the outline, so what is painted near it is seen stretched. The tip of the nose and the lips stand out of the
head by themselves, and Sora's glasses are a thing she wears, not part of her face.

`hero.png` is for the look a new game starts with. A player who picks another skin, hair color or body keeps the
drawn face, whose brows and tones follow what was picked. Delete a picture and the drawn face is back.
