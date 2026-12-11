# Standing rules for the Autumn Valley Railway scene

Read this file at the start of every round. These rules come from what went wrong in earlier rounds. They apply on top of the task you are given.

## The goal
A realistic look, like a photograph of a real valley on a clear autumn afternoon. One file, index.html. No image files, no model files.

## You can see your own work now
You have a tool that opens the page in a real browser, counts errors, and saves pictures you can look at.

- `node ../look.mjs --list` shows the named camera views.
- `node ../look.mjs start` checks the starting camera. `node ../look.mjs lake fall` checks those views. With no names it checks all views.
- It prints errors and frames per second for each view and saves `_look/<view>.jpg`.
- Open the pictures with the Read tool and really look at them.

## Rules

1. Never hand back a broken page. Before you finish, `node ../look.mjs` must print "no errors". A syntax check with node is not enough: in round 4 the page passed the syntax check and still failed on every frame, because a value used while drawing was empty. Errors that happen while drawing only show up in the browser.

2. Look before and after. For each numbered item in your task: take a picture of the view that shows it BEFORE you change anything, and look at it so you know what is wrong. Make the change. Take the picture again and compare it with the words of the task. If the picture does not show what the task asks for, the item is not done, whatever the code says.

3. Check the page early and often. Run `node ../look.mjs start` after every item, not only at the end. If it shows errors, fix them before starting the next item.

4. Every surface is closed. No holes, no missing triangles, no faces that vanish from one side. In round 0 the houses and in round 4 the big rock had every second triangle missing.

5. Natural things show no squares and no flat triangles. Rock, earth, grass, water, snow, leaves and clouds must never show big square patches of one color, rows of blocks, or single flat faces. This fault came back in rounds 2, 3 and 4 on the mountains, the big rock and the slab sides. Detail comes from the shape and from fine grain, not from visible blocks.

6. Anything used while drawing must have a real value before the first frame is drawn.

7. Keep what works. Do not change parts the task does not name. Do not remove the reviewer camera in the page address (`?view=x,y,z,tx,ty,tz` and `&t=seconds`).

8. Stay fast. Note the frames per second the tool prints before you start. Do not finish with a lower number.

9. Work in parts. Do not read the whole file. Read only the parts you change and what they depend on.

10. Leave no scratch files. Only index.html, RULES.md and the `_look` folder stay in this folder.

11. Report honestly. In your final reply, for every item say: done and seen in which picture, or not done, or not sure. Do not say an item is done if you did not see it in a picture.

12. "Done" means the after picture is different from the before picture in the way the task asks. In round 6 the pale patch behind the waterfall was reported as done, but the before and after pictures show the same pale patch. Put the two pictures next to each other in your mind. If you cannot point at the change, the item is not done: say "not done".

13. Nothing is stretched across the map. In rounds 6 to 10 two long straight grey beams ran from the ends of the railway bridge right across the town to a far point on the track, through houses, a road and cars, and nobody saw them. After every change, look at `top` and `air` for any long straight line, beam or sheet that is not a rail or a road, and for anything that passes through a house, a car or a tree. If you find one, remove it even if the task does not name it, and say so in the report.
