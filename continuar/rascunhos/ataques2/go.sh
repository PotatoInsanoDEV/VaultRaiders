# go.sh class id out [extra]
cd C:/Users/gabri/AppData/Local/Temp/claude/s/740198789590/scratchpad/ataques2/root
c=$1; w=$2; o=$3; shift 3
node tools/preview/run.mjs tools/preview/scenes/skill.lua ../out/$o.png --size 460x310 --columns 3 --jobs 2 CLASS=$c WEAPON=$w "$@" 2>&1 | grep -v lint
