S=C:/Users/gabri/AppData/Local/Temp/claude/s/740198789590/scratchpad/mage_skills
node tools/preview/run.mjs $S/skill2.lua $S/$1-hero.png --size ${3:-420x300} --columns ${4:-3} CLASS=Mage WEAPON=$1 VIEW=hero TIMES=$2 $5 $6 2>&1 | grep -v lint
