set -e
D='RoomTest.app/Contents'
mkdir -p "$D/Resources" "$D/MacOS" Harness
cp 'Frontline Signal.app/Contents/Info.plist' "$D/"
cp index.html "$D/Resources/"
python3 - <<'PY'
from pathlib import Path
s=Path('main.swift').read_text().replace('    view.loadFileURL', '''    let test=CommandLine.arguments.dropFirst().first ?? ""
    DispatchQueue.main.asyncAfter(deadline:.now()+1){
      self.view.evaluateJavaScript(test.isEmpty ? "create()" : "menu('join');input.value='\\(test)';join()"){_,e in if let e {print(e)}}
    }
    Timer.scheduledTimer(withTimeInterval:1,repeats:true){_ in
      self.view.evaluateJavaScript("[invite,screenName,mode,err,units.length,t,outcome].join('|')"){val,e in
        print(val ?? "error",e ?? "");fflush(stdout)
      }
    }
    DispatchQueue.main.asyncAfter(deadline:.now()+35){NSApp.terminate(nil)}
    view.loadFileURL''')
s=s.replace("let board=NSPasteboard.general","let board=NSPasteboard.withUniqueName()").replace('"create()"','"nav.firstElementChild.click();let copying=setInterval(()=>{if(invite){clearInterval(copying);draw();buttons.find(b=>b.y===414).fn()}},50);true"')
s=s.replace('let room=Room()', 'let room=Room(); let testBoard=NSPasteboard.withUniqueName()').replace('NSPasteboard.general.string','testBoard.string')
s=s.replace('    DispatchQueue.main.asyncAfter(deadline:.now()+1)', '    self.testBoard.setString("http://127.0.0.1/#"+test,forType:.string)\n    DispatchQueue.main.asyncAfter(deadline:.now()+1)')
s=s.replace("menu('join');input.value='\\(test)';join()", "document.getElementById('joinGame').click();draw();buttons.find(b=>b.x===381).fn();let pasted=setInterval(()=>{if(input.value){clearInterval(pasted);draw();buttons.find(b=>b.x===578).fn()}},50);true")
Path('Harness/main.swift').write_text(s)
PY
swiftc Harness/main.swift Room.swift -o "$D/MacOS/Signal"
codesign --force --sign - RoomTest.app
