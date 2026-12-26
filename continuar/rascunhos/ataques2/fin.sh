D=C:/Users/gabri/AppData/Local/Temp/claude/s/740198789590/scratchpad/ataques2; cd $D/root
r() { c=$1; w=$2; o=$3; shift 3; node tools/preview/run.mjs tools/preview/scenes/skill.lua ../out/F$o.png --size 480x320 --columns 2 --jobs 2 CLASS=$c WEAPON=$w "$@" 2>&1 | grep -v lint; }
r Warrior FrostFang2 1 VIEW=side ZOOM=0.85 TIMES=0.42,0.95
r Warrior FlameEdge2 2 ZOOM=1.15 TIMES=0.46,1.56
r Warrior VoidReaper2 3 VIEW=side ZOOM=0.85 TIMES=0.36,0.47
r Mage FrostFang2 4 ZOOM=1.2 TIMES=0.62,1.4
r Mage FlameEdge2 5 VIEW=close ZOOM=1.25 TIMES=0.62,1.44
r Archer KnightBlade2 6 VIEW=side ZOOM=0.95 TIMES=0.49,0.62
r Archer FrostFang2 7 VIEW=close TIMES=0.36,0.95
r Tank RustySword2 8 TIMES=0.36,0.7
r Tank FrostFang2 9 VIEW=side ZOOM=0.85 TIMES=0.25,0.38
r Tank StormCleaver2 10 VIEW=side ZOOM=0.95 TIMES=0.24,0.44
