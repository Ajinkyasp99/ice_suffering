drag() { a shell input touchscreen swipe "$1" 1700 "$2" 1700 700; }
shot home
a shell input tap 800 1860; pause 1.5; shot characters
key 4; pause 1.5; shot back
a shell input tap 540 800; pause 2; shot ride
drag 400 700; drag 700 300; shot steer
key 4; pause 1; shot paused; a shell input tap 540 1180; pause 1
drag 300 900; drag 300 900; pause 7; shot end
