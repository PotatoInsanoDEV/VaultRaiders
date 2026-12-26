S=C:/Users/gabri/AppData/Local/Temp/claude/s/740198789590/scratchpad/mage_skills
node tools/preview/run.mjs $S/skill2.lua $S/f-$1.png --size 400x300 --columns 1 CLASS=Mage WEAPON=$1 VIEW=${3:-hero} TIMES=$2 ZOOM=${4:-1} $5 2>&1 | grep -v lint
