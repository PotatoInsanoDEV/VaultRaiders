P="C:/Users/gabri/AppData/Local/Claude-Data/claude_pzs8sxrjxfjjc/scratch-workspaces/347540a1-1237-4599-a506-10e52324c1bd/b533349b-4382-4781-afef-f5796be33c07/scratch-2026-12-25-f32c0e/RobloxTreasureQuest"
D=C:/Users/gabri/AppData/Local/Temp/claude/s/740198789590/scratchpad/ataques2
cp -r "$P/src/." $D/root/src/
cp "$P"/tools/preview/*.mjs $D/root/tools/preview/
cat $D/part1.lua $D/part2.lua > $D/root/src/Client/SkillArt/Second.lua
python - <<'X'
r='C:/Users/gabri/AppData/Local/Temp/claude/s/740198789590/scratchpad/ataques2/root/src/Client/SkillFx.lua';s=open(r,encoding='utf8').read()
if 'WaitForChild("Second")' not in s:
	a='return ok and list[skillId] or BuffArt.of(class, skillId)'
	assert a in s
	s=s.replace(a,'return ok and list[skillId] or Second[class][skillId] or BuffArt.of(class, skillId)')
	s=s.replace('local BuffLook = require(script.Parent:WaitForChild("BuffLook"))\n','local BuffLook = require(script.Parent:WaitForChild("BuffLook"))\nlocal Second = require(SkillArt:WaitForChild("Second"))\n')
	open(r,'w',encoding='utf8',newline='\n').write(s)
r='C:/Users/gabri/AppData/Local/Temp/claude/s/740198789590/scratchpad/ataques2/root/tools/preview/scenes/skill.lua';s=open(r,encoding='utf8').read()
if 'NEAR' not in s:
	s=s.replace("local range = skill.Range or 0\n","local range = tonumber(NEAR or '') or skill.Range or 0\nlocal spin = CFrame.Angles(0, math.rad(tonumber(TURN or '0')), 0)\n")
	s=s.replace("	dummies[i] = dummy(at)","	dummies[i] = dummy(spin * at)")
	s=s.replace("local to = view[2]\n","view[1], view[2] = spin * view[1], spin * view[2]\nlocal to = view[2]\n")
	s=s.replace("character(class, CFrame.new(),","character(class, spin,")
	s=s.replace("local target = root.Position + v3(0, 0, -range)","local target = root.Position + spin * v3(0, 0, -range)")
	s=s.replace("ss",'ss')
	open(r,'w',encoding='utf8',newline='\n').write(s)
X
cd $D/root; node tools/preview/check.mjs src/Client/SkillArt/Second.lua src/Client/SkillFx.lua
