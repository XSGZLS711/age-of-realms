"""Package the original verified Windows engine with the game's Windows resource pack."""
from pathlib import Path
from hashlib import sha256
import zipfile,sys
base=Path(__file__).resolve().parent.parent
archive=Path(sys.argv[1])
assert sha256(archive.read_bytes()).hexdigest()=='defccc78669e644861b4247626b01ae362cd9f23975edf19c8bfd2eb1f6a1783'
engine='Godot_v4.5.1-stable_win64.exe'
with zipfile.ZipFile(archive) as src, zipfile.ZipFile(sys.argv[2],'w',compression=zipfile.ZIP_DEFLATED) as dst:
    dst.writestr("AgeOfRealms/Runtime/"+engine,src.read(engine))
    dst.writestr("AgeOfRealms/Start-Windows.cmd",(base/"tools/Start-Windows.cmd").read_text().replace('\n','\r\n'))
    dst.write(base/"build/Realms.pck","AgeOfRealms/Realms.pck")
    for path in ['GODOT-LICENSES.txt','CREDITS.md','README.md','PROGRESS.md','GAME_DESIGN.md','ROADMAP.md','docs/RESEARCH-0.6.md','docs/RESEARCH-0.7.md','docs/RESEARCH-0.8.md']:
        dst.write(base/path,"AgeOfRealms/"+path)
    for image in sorted((base / 'docs' / 'screens').glob('*.jpg')):
        dst.write(image,"AgeOfRealms/docs/screens/"+image.name)
