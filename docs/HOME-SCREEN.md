# Put Smarty Party on the Switch home screen

These steps make a small NSP file, called a forwarder. It adds an icon to the home screen that opens the game from your SD card. The game itself stays in its folder, so you can update it without making a new NSP.

A forwarder also gives the game full memory, so you don't need to hold R any more.

## Before you start

You need:

- A Switch that already runs homebrew and can install and open unsigned NSP files. Homebrew alone isn't always enough for that.
- Smarty Party on the SD card, and working from the Homebrew Menu.
- Your own `prod.keys` file, dumped from your own Switch. Dump it again if you've updated the system since.
- A computer with a web browser.

**Keep `prod.keys` to yourself.** Don't share it, post it or add it to this repo. This project doesn't include keys and can't give you any.

**There's a ban risk.** Nintendo can ban a console that has homebrew NSPs installed. If you use emuMMC, install the forwarder there and keep it offline.

## 1. Check the game's path

1. On the SD card, the game should be in `switch/know-it-alps`, with `main.lua` directly inside.
2. Rename the love-nx `.nro` file in that folder to `love.nro`.
3. Start it once from the Homebrew Menu to make sure it still works.

The path for the forwarder is now:

```
/switch/know-it-alps/love.nro
```

## 2. Make the NSP

1. On your computer, open the [NSP Forwarder Generator](https://nsp-forwarder.n8.io/) and stay on **NRO Forwarder**.
2. Click the picture box and choose [`icon.jpg`](../icon.jpg) from the game folder. Keep the whole picture in the crop.
3. Fill in the form:

   | Field | What to enter |
   |---|---|
   | App Title | `Smarty Party` |
   | Publisher | Your name |
   | NRO Path | `/switch/know-it-alps/love.nro` |
   | Prod Keys | Your own `prod.keys` file |

4. Click **Generate NSP**. The file downloads as `Smarty Party [title ID].nsp`.

The title ID is picked at random. Write it down: if you ever remake the forwarder, turn on **Advanced Mode** and enter the same one, so you don't end up with two icons.

Going by its [source code](https://github.com/TooTallNate/switch-tools/tree/main/apps/nsp-forwarder), the generator builds the NSP inside your browser and doesn't upload your keys. It does record the title, publisher and path you typed. If you'd rather not use a website, see [Other ways](#other-ways).

## 3. Install it

1. Copy the `.nsp` file to the SD card.
2. On the Switch, open the homebrew installer you normally use, such as DBI, Goldleaf or Sphaira.
3. Find the `.nsp` file and install it.
4. Go to the home screen and open Smarty Party.

You can delete the `.nsp` file afterwards. Keep the `know-it-alps` folder, because the icon opens the game from there.

## Other ways

- **On the Switch:** [Sphaira](https://github.com/ITotalJustice/sphaira) can install a forwarder for any `.nro` without a computer. Turn on installing under **Advanced > Install options**, then find `love.nro`, open its options and choose the forwarder option. Set the name to Smarty Party and the icon to `icon.jpg`, or it uses LÖVE's own. Recent versions can also save the forwarder as an NSP.
- **On a computer, offline:** [NTON](https://github.com/rlaphoenix/nton) is a command-line tool for Windows that needs Python 3.10 or newer. Put `prod.keys` in the folder you run it from, with `love.nro` and `icon.jpg`:

  ```
  pip install nton
  nton build "love.nro" --sdmc "/switch/know-it-alps/love.nro" --name "Smarty Party" --publisher "Your name" --icon "icon.jpg"
  ```

## If something goes wrong

| What happens | What to do |
|---|---|
| The generator gives an error about keys | Your `prod.keys` is probably out of date. Dump it again from your Switch. |
| "The software was closed because an error occurred" straight away | The console can't open unsigned NSPs yet, or your keys were out of date when you made the file. |
| It starts loading, then crashes | The path is wrong. It has to match the folder and file name on the SD card exactly, and start with `/`. |
| The LÖVE screen opens instead of the game | `love.nro` isn't in the same folder as `main.lua`. |
| The icon is a question mark | Use the `icon.jpg` from this repo. It has to be a 256 x 256 JPEG with no extra data in it. |
| It stopped working after a system update | Make a new forwarder with the same title ID. |
