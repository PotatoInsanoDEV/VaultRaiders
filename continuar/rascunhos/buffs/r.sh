#!/bin/bash
# r.sh out args...
ROOT="C:/Users/gabri/AppData/Local/Claude-Data/claude_pzs8sxrjxfjjc/scratch-workspaces/347540a1-1237-4599-a506-10e52324c1bd/b533349b-4382-4781-afef-f5796be33c07/scratch-2026-12-25-f32c0e/RobloxTreasureQuest"
W="C:/Users/gabri/AppData/Local/Temp/claude/s/740198789590/scratchpad/buffs"
out=$1; shift
cd $W/tool && node run.mjs $ROOT/tools/preview/scenes/buff.lua $W/$out.png "$@" 2>&1 | grep -v "unknown global"
