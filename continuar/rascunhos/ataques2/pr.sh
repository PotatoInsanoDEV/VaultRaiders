cd C:/Users/gabri/AppData/Local/Temp/claude/s/740198789590/scratchpad/ataques2
cp part1.lua root/src/Client/SkillArt/Second.lua; echo 'return Skills' >> root/src/Client/SkillArt/Second.lua
cd root; o=$1; shift; node tools/preview/run.mjs ../pieces.lua ../out/$o.png --size 440x360 --columns 4 --jobs 3 "$@" 2>&1 | grep -v lint | head -20
