extends RefCounted
class_name GameCatalog

# Age-appropriate games from the uploaded Pixel Mix Arcade source.
# The source's adults-only card pack is intentionally not included.

const MINI_GAMES: Array[Dictionary] = [
    {"id":"snake","icon":"🐍","name":"Snake","description":"Eat food, grow, and avoid walls and yourself.","kind":"classic"},
    {"id":"pacman","icon":"👻","name":"Maze Chomp","description":"Collect dots while avoiding roaming ghosts.","kind":"maze"},
    {"id":"zombie","icon":"🧟","name":"Zombie Tag","description":"Dodge cartoon zombies and survive the arena.","kind":"action"},
    {"id":"pong","icon":"🏓","name":"Pong","description":"Move your paddle vertically; beat the CPU.","kind":"sports"},
    {"id":"breakout","icon":"🧱","name":"Breakout","description":"Bounce the ball into the brick wall.","kind":"classic"},
    {"id":"flappy","icon":"🐦","name":"Flappy Flyer","description":"Tap to flap through the gaps.","kind":"arcade"},
    {"id":"invaders","icon":"👾","name":"Space Invaders","description":"Move and fire at the invaders.","kind":"shooter"},
    {"id":"asteroids","icon":"🚀","name":"Asteroids","description":"Steer and shoot drifting rocks.","kind":"shooter"},
    {"id":"dino","icon":"🦖","name":"Dino Runner","description":"Jump over obstacles.","kind":"runner"},
    {"id":"mines","icon":"💣","name":"Minesweeper","description":"Reveal safe cells and avoid hidden mines.","kind":"puzzle"},
    {"id":"memory","icon":"🧠","name":"Memory Match","description":"Find all matching pairs.","kind":"puzzle"},
    {"id":"ttt","icon":"❌","name":"Tic-Tac-Toe","description":"Play a grid match against the CPU.","kind":"board"},
    {"id":"connect","icon":"🔴","name":"Connect Four","description":"Drop discs and connect four.","kind":"board"},
    {"id":"2048","icon":"🔢","name":"2048","description":"Swipe tiles to combine matching numbers.","kind":"puzzle"},
    {"id":"simon","icon":"🎨","name":"Simon Says","description":"Watch the sequence, then repeat it.","kind":"memory"},
    {"id":"dodge","icon":"🌧️","name":"Dodge Rain","description":"Avoid falling hazards.","kind":"arcade"},
    {"id":"fruit","icon":"🍎","name":"Fruit Catcher","description":"Move the basket to catch fruit.","kind":"arcade"},
    {"id":"racer","icon":"🏎️","name":"Mini Racer","description":"Change lanes and dodge traffic.","kind":"racing"},
    {"id":"platform","icon":"🦘","name":"Platform Jumper","description":"Jump between platforms.","kind":"platform"},
    {"id":"whack","icon":"🐹","name":"Whack-a-Mole","description":"Tap the mole as it appears.","kind":"reaction"},
    {"id":"lights","icon":"💡","name":"Lights Out","description":"Flip tiles and turn every light off.","kind":"puzzle"},
    {"id":"slide","icon":"🧩","name":"Slide Puzzle","description":"Slide numbered tiles into order.","kind":"puzzle"},
    {"id":"stack","icon":"🏗️","name":"Tower Stack","description":"Drop moving blocks and build a tower.","kind":"timing"},
    {"id":"frog","icon":"🐸","name":"Road Hopper","description":"Hop across traffic to the finish.","kind":"arcade"},
    {"id":"duck","icon":"🦆","name":"Duck Spotter","description":"Tap the flying ducks before they leave.","kind":"aim"},
    {"id":"cave","icon":"🚁","name":"Cave Copter","description":"Control altitude and stay inside the tunnel.","kind":"runner"},
    {"id":"missile","icon":"☄️","name":"Meteor Shield","description":"Tap falling meteors before they reach the shield.","kind":"defense"},
    {"id":"rps","icon":"✌️","name":"Rock Paper Scissors","description":"First to five round wins beats the CPU.","kind":"board"},
    {"id":"draw","icon":"🤠","name":"Quick Draw","description":"React when the signal appears.","kind":"reaction"},
    {"id":"ski","icon":"⛷️","name":"Ski Dash","description":"Steer left and right around trees.","kind":"runner"},
    {"id":"tycoon","icon":"🍕","name":"Pizza Tycoon","description":"Build a pizza business and earn cash.","kind":"tycoon"},
    {"id":"taprush","icon":"👆","name":"Tap Rush","description":"Tap as fast as you can before time expires.","kind":"reaction"},
    {"id":"balloons","icon":"🎈","name":"Balloon Pop","description":"Pop rising balloons before they escape.","kind":"aim"},
    {"id":"aim","icon":"🎯","name":"Aim Trainer","description":"Hit each target before it vanishes.","kind":"aim"},
    {"id":"stroop","icon":"🌈","name":"Colour Clash","description":"Choose the ink colour, not the word.","kind":"puzzle"},
    {"id":"numtap","icon":"🔢","name":"Number Sprint","description":"Tap numbers in ascending order.","kind":"reaction"},
    {"id":"hilo","icon":"🃏","name":"Higher or Lower","description":"Guess whether the next card is higher or lower.","kind":"cards"},
    {"id":"gflip","icon":"🔄","name":"Gravity Flip","description":"Flip gravity to avoid obstacles.","kind":"arcade"},
    {"id":"bounce","icon":"🏀","name":"Wall Bounce","description":"Keep the ball in play as it speeds up.","kind":"sports"},
    {"id":"coins","icon":"🪙","name":"Coin Grab","description":"Collect coins and avoid hazards.","kind":"arcade"},
    {"id":"mathq","icon":"➕","name":"Quick Maths","description":"Answer sums before the timer runs out.","kind":"quiz"},
    {"id":"power","icon":"🏹","name":"Power Shot","description":"Stop the moving marker near the centre.","kind":"timing"},
    {"id":"beat","icon":"🎵","name":"Beat Tap","description":"Tap notes as they reach the line.","kind":"rhythm"},
    {"id":"skyhop","icon":"☁️","name":"Sky Hopper","description":"Bounce between platforms without falling.","kind":"platform"},
    {"id":"slots","icon":"🔷","name":"Symbol Shuffle","description":"Remember and repeat the growing symbol pattern.","kind":"luck"},
    {"id":"gridmem","icon":"🟦","name":"Pattern Recall","description":"Repeat the growing sequence of tiles.","kind":"memory"},
    {"id":"lander","icon":"🌙","name":"Moon Lander","description":"Use gentle thrust to land safely.","kind":"physics"},
    {"id":"lasers","icon":"⚡","name":"Laser Dodge","description":"Move away from the warning line.","kind":"reaction"},
    {"id":"wbomb","icon":"🟣","name":"Whack or Decoy","description":"Tap friendly shapes and avoid harmless decoys.","kind":"reaction"},
    {"id":"darts","icon":"🎯","name":"Darts","description":"Time each throw toward the centre.","kind":"aim"},
    {"id":"quiz","icon":"🧠","name":"Quick Quiz","description":"Answer a short set of trivia questions.","kind":"quiz"}
]

const ADVENTURE_3D: Array[Dictionary] = [
    {"id":"backrooms_5","icon":"🟨","name":"THE BACKROOMS: OPERATION HYDRITE","description":"A.S.D. hazmat operatives recover Hydrite across five unstable thresholds. Meet each quota, then outrun the collapse and the creatures. Optional LAN co-op.","kind":"horror","engine":"adventure3d","mode":"backrooms"},
    {"id":"night_shift","icon":"🌘","name":"Night Shift: Blackout","description":"Restore emergency power in a dark facility while three roaming creatures search the halls. Optional LAN co-op.","kind":"horror","engine":"adventure3d","mode":"night_shift"},
    {"id":"neon_breach","icon":"⚡","name":"Neon Breach","description":"First-person sci-fi action across five enemy-filled sectors. Use a pulse blaster, collect energy cores and escape. Optional LAN co-op.","kind":"action","engine":"adventure3d","mode":"neon_breach"},
]

const WORLDS_3D: Array[Dictionary] = [
    {"id":"pizza3d","icon":"🍕","name":"Pizza Empire 3D","description":"Build a pizza city and grow your restaurant empire.","currency":"$","tap":"BAKE","color":Color("#e0473a"),"buildings":["Pizza Oven","Pastry Shop","Delivery Bike","Pizzeria Chain","Pizza Factory","Pizza HQ Tower"]},
    {"id":"farm3d","icon":"🚜","name":"Farm Simulator 3D","description":"Grow crops, raise animals and expand your farm.","currency":"$","tap":"HARVEST","color":Color("#ffd65a"),"buildings":["Crop Patch","Chicken Coop","Red Barn","Grain Silo","Tractor","Mega Greenhouse"]},
    {"id":"space3d","icon":"🚀","name":"Space Miner 3D","description":"Mine asteroids and build a galactic empire.","currency":"⬢","tap":"MINE","color":Color("#9aa7c7"),"buildings":["Mining Pod","Laser Drill","Refinery","Solar Array","Space Station","Dyson Sphere"]},
    {"id":"park3d","icon":"🎡","name":"Theme Park Tycoon 3D","description":"Build rides and expand a colourful theme park.","currency":"$","tap":"SELL TICKET","color":Color("#ff2e88"),"buildings":["Carousel","Ferris Wheel","Roller Coaster","Haunted House","Water Slide","Fairy Castle"]},
    {"id":"robot3d","icon":"🤖","name":"Robot Factory 3D","description":"Automate production and build a robot empire.","currency":"⚙","tap":"BUILD","color":Color("#3df2ff"),"buildings":["Assembler","Conveyor Line","Worker Bot","Mega Arm","AI Core","Giga Factory"]}
]
