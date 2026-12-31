# Adding questions

Make a new file in this folder ending in `.txt`. Any name works.

    name: Family Night

    # Our Family
    2 | Who burned the turkey in 2019? | Dad | Mum | Grandpa | The dog
    list | Which of these have we owned? | Civic, Tent, Canoe, Piano, Drone, Sled, Kayak | Yacht, Horse, Tractor, Jet ski, Hot tub
    number | How many stairs are in our house? | 14 | 5 | 40 | stairs
    dash | Who's older? | Aunt Jo | Uncle Pete

`# Something` starts a category. Reuse a name from another pack to add to it, or invent one.

| Line | What goes in it | Used in |
|---|---|---|
| `1`, `2` or `3` | question, RIGHT answer, three wrong ones (1 easy, 2 medium, 3 hard) | The Warm-Up, Your Pick and all the other modes |
| `list` | question, 7 or more right items, 5 or more wrong items, split by commas | Find the Seven |
| `number` | question, answer, lowest and highest on the line, unit (can be blank) | Plant Your Flag |
| `dash` | question, RIGHT answer, wrong answer | The Square Race |
| `picture1`, `picture2` or `picture3` | question, RIGHT answer, three wrong ones, picture file, style (can be left out) | Picture This, The Warm-Up, Your Pick and the smaller games |
| `tune1`, `tune2` or `tune3` | question, RIGHT answer, three wrong ones, sound file | The same as pictures |

## Your own photos and sounds

Put pictures in `packs/pictures` and sounds in `packs/tunes`, then name the file in the line:

    # Our Family
    picture1 | Whose baby photo is this? | Dad | Mum | Uncle Pete | Aunt Jo | baby1.jpg | pixels
    picture2 | Where was this? | Tobermory | Banff | Gaspe | Lunenburg | trip.jpg
    tune2 | Who's playing? | Isla | Mo | Colin | The neighbour | recording.ogg

- Pictures can be `.png` or `.jpg`. About 800 pixels across is plenty.
- Sounds can be `.ogg`, `.mp3` or `.wav`. 5 to 15 seconds is best, and they loop.
- Styles: `pixels` starts blocky and sharpens. `silhouette` starts as a black shadow, for `.png` files with a clear background. `mystery` picks one of the two. Leave it out for a plain picture.
- Keep file names simple: letters, numbers and dashes.

## Tips

- The game shuffles the answers.
- Keep questions under about 120 letters, answers under 30 and list items under 20.
- Don't use the | symbol inside a question, or commas inside a list item.
- Save the file as UTF-8 text.
- A new category works best with medium and hard questions as well as lists and numbers. Dashes are optional: the final can make two-answer questions from ordinary ones.
- In the show, choose "We'll choose" under Categories to pick your category or your whole pack as a square.

Restart the game to load changes. The Question packs screen (main menu, Categories, then the left button) tells you if any lines couldn't be read.
