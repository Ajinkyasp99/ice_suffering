drag() { a shell input touchscreen swipe "$1" 1700 "$2" 1700 700; }
shot home
a shell input tap 290 2270; pause 1.5; shot garage
key 4; pause 1.5; shot back
a shell input tap 540 800; pause 2; shot ride
drag 400 700; drag 700 300; shot steer
key 4; pause 1; shot paused; a shell input tap 540 1390; pause 1.5
a shell input tap 540 800; pause 2
drag 300 900; drag 300 900; pause 7; shot end
