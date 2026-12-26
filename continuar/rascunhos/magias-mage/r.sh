# r.sh "Weapons" view times zoom size extra
S=C:/Users/gabri/AppData/Local/Temp/claude/s/740198789590/scratchpad/mage_skills
for w in $1; do node tools/preview/run.mjs tools/preview/scenes/skill.lua $S/$w-$2.png --size ${5:-420x280} --columns 3 CLASS=Mage WEAPON=$w VIEW=$2 ${3:+TIMES=$3} ZOOM=${4:-1} $6 2>&1 | grep -v lint; done
