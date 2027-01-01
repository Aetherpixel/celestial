# Celestial
A modding base for Celeste Classic, coded from scratch.

## Features
> Custom controls via SDL Scancodes
>
> Checkpoint system
> 
> Directional room exits
> 
> Horizontal springs and platforms
> 
> Level table system with string loading and music switching
> 
> Multi-berry support
> 
> Object draw layering
> 
> Plenty of unused tokens and spritespace
> 
> Scrolling camera
> 
> Scrolling level support
> 
> Zooming

## Info
Most basic information can be found here. Do note that there is a notes tab within the cart that contains a little more explanation. If need help, just ask around in [#mod-dev of the Celeste Classic Discord server!](https://discord.com/invite/9Dm3NCS)

## Level Table
Celestial completely overhauls the vanilla loading system, loading levels from strings containing all info about a level. Here's an example of a room from (16,16) to (31,31)

<p><code>"x, y, w-1, h-1, title"
"16,16,15,15,room 1"</code></p>

If you were to put a width of 16, you'd load from tile 0 to tile 0+16, which is actually 17 tiles wide.

## Mapdata - String Level Loading
To get the string necessary for a level, be in the desired room and run <code>get_mapdata()</code>. Copy the data into your clipboard, then past it in the desired room index. You can just set the level position to (0,0) and the dimensions to be the same as from the room you copied.

<p><code>"0,0,31,31", (level 3)

[3]="0000b9..."</code></p>

The cart loads Summit from hex, so you can see another example there.

## Layers
Like [evercore](https://github.com/CelesteClassic/evercore), the draw layering is fully variable.
> Layer < 0 - Behind tiles
> 
> Layer <= 1 - Between tiles & player
> 
> Layer > 1 - Ahead of player

## Documentation
### Globals
> camx/camy - The camera's x/y position
>
> do_timer - Whether to count up on the timer
>
> plr - The player object
>
> pause_plr - Whether the player is paused or not
> 
> roomid - The ID of the current loaded room
> 
> room {x, y, w-1, h-1, pw, ph, title} - All of the current room's information, including the pixel width and height (pw & ph)

### Functions
> build_tbl(names, values) - Returns a table with named indices and their respective values
>
> key/keyp(name) - Whether input [name] is held/pressed
> 
> kill_plr()- Kills the player

## Objects
### Variables
> class - Object's class
>
> x - Object's X position
>
> y - Object's Y position
> 
> solid - Determines whether other objects collide with this one
> 
> hitbox - Required for physics interactions, 8x8 square by default

### Functions
> cam_center(obj,full) - Centers the camera target on an object, also centers camera if {full} is true
>
> init_obj(class, x, y, layer, tile) - Init an object at (x,y)
> 
> init_smoke(obj, xo, yo) - Init smoke at obj with optional positional offsets
>
> move_obj(obj, xo, yo, xstart, ystart, noclip) - Move an object, collides with others by default
>
> move_axis(obj, axis, amount, start, noclip) - Same as move_obj, just on one axis
