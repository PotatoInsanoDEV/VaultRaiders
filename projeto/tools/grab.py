# grab.py <blob id> <output name>: copies a saved screenshot into the project folder
import glob, os, shutil, sys
base = '\\\\?\\' + os.path.expanduser('~') + '\\.claude\\projects'
for folder, _, files in os.walk(base):
    for name in files:
        if sys.argv[1] in name:
            shutil.copy(os.path.join(folder, name), '\\\\?\\' + os.path.abspath(sys.argv[2]))
            print(sys.argv[2])
            sys.exit()
sys.exit('not found')
