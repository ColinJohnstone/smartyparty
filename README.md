<p align="center"><img src="icon.jpg" width="200" alt="Smarty Party icon"></p>

# Smarty Party

An original party quiz for 1 to 8 players, or up to 40 on their phones, made for a homebrew Nintendo Switch. It also runs on a computer. It's written in Lua for [LÖVE](https://love2d.org), so there's nothing to compile.

![Title screen](docs/title.jpg)

- About 6,300 questions in 22 categories, 745 of them pictures and tunes
- 16 games, plus computer players when you're short of people
- 36 pixel-art characters, or make a person of your own
- Works with controllers, single Joy-Cons, the touch screen and phones
- Phone Party: everyone scans a code on the TV and answers on their own phone, with no app

| | |
|---|---|
| ![Phone Party](docs/phone-party.jpg) | ![What a phone shows](docs/phones.jpg) |
| ![Boss Battle](docs/boss-battle.jpg) | ![Picture This](docs/picture-this.jpg) |
| ![Timeline](docs/timeline.jpg) | ![Step Up](docs/step-up.jpg) |

## Play it on a Switch

You need a Switch that already runs homebrew.

1. Download this repo with **Code > Download ZIP** and unzip it.
2. Rename the folder to `know-it-alps` and copy it into the `switch` folder on your SD card.
3. Download [love-nx](https://github.com/retronx-team/love-nx/releases), version 11.5-nx1, and put the `.nro` file inside that folder, next to `main.lua`.
4. Open the Homebrew Menu with full memory by holding R while you launch an installed game, then start the `.nro`.

Profiles and settings are saved outside the game folder, in `switch/know-it-alps-saves.txt`, so you can replace the folder to update. Keep the `.nro` file and any question packs you've added.

### Put it on the home screen

To open the game from its own icon, follow [Put Smarty Party on the home screen](docs/HOME-SCREEN.md). You'll need the `prod.keys` file from your own Switch.

## Play it on a computer

Install [LÖVE 11.5](https://love2d.org), then drag this folder onto it. The keyboard controls are in [READ ME FIRST.txt](READ%20ME%20FIRST.txt).

## The games

| Group | Games |
|---|---|
| Main events | The Big Show, Phone Party, One Category, Party Night, Boss Battle |
| Quick quizzes | Buzzer Battle, Hot Potato, Wager, Step Up, Blackout, Picture This |
| Brain games | Timeline, Higher or Lower, Brain Race |
| Just you | Three Strikes, Brain Test |

The rules for each one are in [READ ME FIRST.txt](READ%20ME%20FIRST.txt), and in the pause menu while you play.

## Play with phones

The Switch and the phones need to be on the same Wi-Fi. Choose Phone Party, then scan the code on the TV. For the other games, press the top button on "Who's playing?" and switch Phones on, and each phone works as a controller.

The game runs a small web server on your own network, on port 8080, and never goes on the internet. Anyone on that Wi-Fi can open the page, and you can remove players before you start. Guest networks usually stop devices from seeing each other, so use your main one.

## Add your own questions

Questions are plain text files. [How to add questions](packs/HOW%20TO%20ADD%20QUESTIONS.md) explains the format. Timeline and Higher or Lower use the two lists in [`facts`](facts).

## What's where

| Path | What it is |
|---|---|
| `main.lua` | Startup, input, the pause menu and several of the games |
| `show.lua`, `rounds/` | The Big Show and its rounds |
| `boss.lua`, `buzzer.lua`, `timeline.lua` and others | One file for each of the other games |
| `phones.lua`, `phone.html`, `crowd.lua` | The phone connection, the page phones open, and Phone Party |
| `cast.lua`, `person.lua`, `monsters.lua`, `sprite.lua` | The pixel art, drawn in code |
| `packs/`, `facts/` | Questions, pictures, tunes and facts |
| `audio/`, `voice/` | Music, sound effects and the host's voice |

## Versions

The version is on the title screen, and it's set in `name.lua`. [CHANGELOG.md](CHANGELOG.md) lists what's new in each one.

## Credits

The emoji, flags, constellation lines, font and voice model come from open projects. They're listed in [THIRD-PARTY.md](THIRD-PARTY.md). Where the questions were checked is in [SOURCES.md](packs/SOURCES.md) and [SOURCES-2026.md](packs/SOURCES-2026.md).

This is a fan-made project. It isn't connected with Nintendo or with the owners of anything the questions mention.
