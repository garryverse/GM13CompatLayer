## GMOD 13 COMPATIBILITY LAYER
### An experimental Garry's Mod 13 compatibility layer for Garry's Mod 12

<hr>

## DEVELOPMENT IS ON PAUSE UNTIL V2.0, THE BIG C++ REFACTOR!
#### ➤ I have hit the limit of what can be done within lua alone. <br> Hold tight. This will be the biggest update yet and will take a while to release!

<hr>

### ✲ Key Features
- Extended math, string & table libraries
- Backported net library implementation
- Backported file library syntax
- Basic sound library
- Many other tiny things between 12↔13 fixed!

### 🕮 Setup Instructions
##### ⮞ DO NOT PUT INSIDE YOUR ADDONS FOLDER! ⮜
- [Download the files](https://github.com/CosmicStar98/GM13CompatLayer/archive/refs/heads/master.zip)
- Extract the contents to the "garrysmod" folder within your install of Garry's Mod 12
- **You should have this after:**
    - `garrysmod/lua/`
        - `autorun/!!!sh_load.lua`
    - `garrysmod/lua/ext/ ...`
    - `garrysmod/lua/libs/ ...`
    - `garrysmod/scripts/`
        - `/surfaceproperties.txt`
        - `/surfaceproperties_hl2.txt`
        - `/surfaceproperties_manifest.txt`
- Boom, you're done!

### 🕫 Q & A
- Q: "why not addons folder?"
- A: this needs to load before all addons. when inside `/addons/` it doesn't load at the right time, causing many errors.

### 🖈 TODO LIST:
#### (priority high 🠆 low)
- lua headers
- make a module base
- native net lib
- native file lib
- http lib
- bass lib (native sound lib)

<hr>