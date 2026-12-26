import Cocoa
import WebKit
class Game: NSObject, NSApplicationDelegate, WKScriptMessageHandler {
 let room=Room()
 let browserRoom=Room()
 @objc func openBrowserMenu(){
    browserRoom.browserOnly=true
    if let port=browserRoom.server?.port,let url=URL(string:"http://"+lanAddress()+":"+String(port.rawValue)+"/"){NSWorkspace.shared.open(url);return}
    browserRoom.start(view)
 }
 var window:NSWindow!
 var view:WKWebView!
 func applicationDidFinishLaunching(_ notification: Notification) {
    let menu=NSMenu(), root=NSMenuItem()
    menu.addItem(root)
    root.submenu=NSMenu()
    root.submenu!.addItem(withTitle:"Open Browser Menu",action:#selector(openBrowserMenu),keyEquivalent:"b").target=self
    root.submenu!.addItem(withTitle:"Quit Frontline Signal",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
    let edit=NSMenuItem()
    menu.addItem(edit)
    edit.submenu=NSMenu(title:"Edit")
    edit.submenu!.addItem(withTitle:"Paste",action:#selector(NSText.paste(_:)),keyEquivalent:"v")
    edit.submenu!.addItem(withTitle:"Copy",action:#selector(NSText.copy(_:)),keyEquivalent:"c")
    edit.submenu!.addItem(withTitle:"Select All",action:#selector(NSText.selectAll(_:)),keyEquivalent:"a")
    NSApp.mainMenu=menu
    let config=WKWebViewConfiguration()
    config.userContentController.add(self,name:"progress")
    config.userContentController.add(self,name:"rooms")
    let level=UserDefaults.standard.integer(forKey:"sector")
    config.userContentController.addUserScript(WKUserScript(source:"window.savedSector=\(level)",injectionTime:.atDocumentStart,forMainFrameOnly:true))
    let frame=NSScreen.main!.visibleFrame
    let w=min(1280,frame.width*0.96,(frame.height-50)*1280/760)
    let rect=NSRect(x:0,y:0,width:w,height:w*760/1280)
    window=NSWindow(contentRect:rect,styleMask:[.titled,.closable,.miniaturizable,.resizable],backing:.buffered,defer:false)
    window.title="Frontline Signal • Main Menu"
    window.contentMinSize=NSSize(width:850,height:505)
    view=WKWebView(frame:rect,configuration:config)
    window.contentView=view
    window.center()
    window.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps:true)
    let url=Bundle.main.url(forResource:"index",withExtension:"html")!
    view.loadFileURL(url,allowingReadAccessTo:url.deletingLastPathComponent())
 }
 func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
    guard message.frameInfo.isMainFrame,message.frameInfo.request.url?.isFileURL==true else{return}
    if message.name=="rooms",let action=message.body as? String{
      if action=="home"{window.title="Frontline Signal • Main Menu";return}
      if action=="game"{window.title="Frontline Signal";return}
      if action=="pasteRoom" {
        let value=(NSPasteboard.general.string(forType:.string) ?? "").trimmingCharacters(in:.whitespacesAndNewlines)
        let code=String(value.split(separator:"#").last ?? "").uppercased()
        let valid=code.range(of:"^[0-9A-Z]{1,7}-[0-9A-Z]{1,4}-[A-F0-9]{8}$",options:.regularExpression) != nil
        view.callAsyncJavaScript("acceptCode(code)",arguments:["code":valid ? code : ""],in:nil,in:.page,completionHandler:nil)
        return
      }
      if action=="start"{room.start(view)}
      if action=="close"{room.close()}
      if action.hasPrefix("copy:"),action.count<150 {
        let text=String(action.dropFirst(5))
        let board=NSPasteboard.general
        board.clearContents()
        let success=board.setString(text,forType:.string) && board.string(forType:.string)==text
        let link=text.hasPrefix("http://")
        view.evaluateJavaScript("copied(\(success),\(link))")
      }
      return
    }
    if let level=message.body as? Int { UserDefaults.standard.set(level,forKey:"sector") }
 }
 func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication)->Bool {true}
}
let app=NSApplication.shared
let game=Game()
app.delegate=game
app.setActivationPolicy(.regular)
app.run()
