import Foundation
import Network
import WebKit

func lanAddress() -> String {
 var list:UnsafeMutablePointer<ifaddrs>?
 guard getifaddrs(&list)==0 else{return "127.0.0.1"}
 defer{freeifaddrs(list)}
 var p=list
 var fallback="127.0.0.1"
 while let ptr=p {
   let item=ptr.pointee
   p=item.ifa_next
   guard let a=item.ifa_addr,a.pointee.sa_family==AF_INET else{continue}
   var buf=[CChar](repeating:0,count:64)
   getnameinfo(a,socklen_t(a.pointee.sa_len),&buf,64,nil,0,NI_NUMERICHOST)
   let ip=String(cString:buf)
   if privateIP(ip){
     if String(cString:item.ifa_name).hasPrefix("en"){return ip}
     fallback=ip
   }
 }
 return fallback
}
func privateIP(_ ip:String)->Bool{
 let a=ip.split(separator:".").compactMap{UInt8($0)}
 return a.count==4 && (a[0]==10 || (a[0]==192 && a[1]==168) || (a[0]==172 && (16...31).contains(a[1])) || ip=="127.0.0.1")
}
class Room {
 var browserOnly=false
 weak var view:WKWebView?
 var server:NWListener?
 var generation=0
 var key="",guest=""
 var page=Data()
 var openCount=0
 func close(){webRooms.removeAll();generation+=1;server?.cancel();server=nil;guest="";key=""}
 func start(_ web:WKWebView){
   close()
   view=web
   let id=generation
   let ip=lanAddress()
   key=String(UUID().uuidString.prefix(8))
   do {
     page=try Data(contentsOf:Bundle.main.url(forResource:"index",withExtension:"html")!)
     let listener=try NWListener(using:.tcp,on:.any)
     server=listener
     listener.stateUpdateHandler={ [weak self] state in
       guard let self,self.generation==id else{return}
       switch state{
       case .ready:
         guard let port=self.server?.port else{return}
         if self.browserOnly {
           if let url=URL(string:"http://"+ip+":"+String(port.rawValue)+"/"){NSWorkspace.shared.open(url)}
           return
         }
         self.view?.evaluateJavaScript("roomReady('\(ip)',\(port.rawValue),'\(self.key)')")
       case .failed(_):self.close();self.view?.evaluateJavaScript("roomFailed()")
       default:break
       }
     }
     listener.newConnectionHandler={ [weak self] conn in
       guard let self,id==self.generation,self.openCount<24,case let .hostPort(host,_)=conn.endpoint,privateIP(String(describing:host).components(separatedBy:"%")[0].replacingOccurrences(of:"::ffff:",with:"")) else{conn.cancel();return}
       self.openCount+=1
       conn.stateUpdateHandler={ [weak self] state in if case .cancelled=state{self?.openCount-=1} }
       conn.start(queue:.main)
       DispatchQueue.main.asyncAfter(deadline:.now()+4){conn.cancel()}
       self.read(conn,Data(),id)
     }
     listener.start(queue:.main)
   }catch{close();web.evaluateJavaScript("roomFailed()")}
 }
 func read(_ conn:NWConnection,_ initial:Data,_ id:Int){
   conn.receive(minimumIncompleteLength:1,maximumLength:8192){[weak self] chunk,_,eof,error in
     guard let self,id==self.generation,let chunk,error==nil else{conn.cancel();return}
     let data=initial+chunk
     guard data.count<=140000 else{conn.cancel();return}
     guard let split=data.range(of:Data("\r\n\r\n".utf8)) else{
       if !eof{self.read(conn,data,id)}else{conn.cancel()};return
     }
     let headers=String(decoding:data[..<split.lowerBound],as:UTF8.self).components(separatedBy:"\r\n")
     let path=headers[0].split(separator:" ")
     guard path.count==3 else{conn.cancel();return}
     if path[0]=="GET" && path[1]=="/"{self.reply(conn,self.page,true);return}
     guard path[0]=="POST",let header=headers.first(where:{$0.lowercased().hasPrefix("content-length:")}),let len=Int(header.dropFirst(15).trimmingCharacters(in:.whitespaces)),(1...131072).contains(len) else{self.reply(conn,Data("false".utf8));return}
     let body=data[split.upperBound...]
     if body.count<len{if !eof{self.read(conn,data,id)}else{conn.cancel()};return}
     self.relay(conn,String(path[1]),Data(body),headers)
   }
 }
 final class BrowserRoom {
   let token=UUID().uuidString
   let code=String(UUID().uuidString.prefix(8))
   var last=Date(),guest="",state=Data("{\"waiting\":true}".utf8)
   var packet:Data?
 }
 var webRooms=[String:BrowserRoom]()
 func relay(_ conn:NWConnection,_ route:String,_ data:Data,_ headers:[String]) {
   let no=Data("false".utf8)
   webRooms=webRooms.filter{Date().timeIntervalSince($0.value.last)<18}
   if route=="/create" || route.hasPrefix("/owner/") || route.hasPrefix("/end/"){
     guard headers.contains(where:{$0.lowercased()=="x-frontline: 1"}) else{reply(conn,no);return}
     if route=="/create"{
       guard webRooms.count<6,let port=server?.port else{reply(conn,no);return}
       let room=BrowserRoom()
       webRooms[room.code]=room
       reply(conn,Data("{\"ip\":\"\(lanAddress())\",\"port\":\(port.rawValue),\"key\":\"\(room.code)\",\"token\":\"\(room.token)\"}".utf8))
       return
     }
     guard let room=webRooms.values.first(where:{$0.token==String(route.split(separator:"/").last ?? "")}) else{reply(conn,no);return}
     if route.hasPrefix("/end/"){webRooms.removeValue(forKey:room.code);reply(conn,no);return}
     room.last=Date()
     if data.count>2{room.state=data}
     let pending=room.packet
     room.packet=nil
     reply(conn,Data("{\"packet\":".utf8)+(pending ?? Data("null".utf8))+Data("}".utf8))
     return
   }
   guard data.count<=2048,let obj=try? JSONSerialization.jsonObject(with:data) as? [String:Any],let who=obj["who"] as? String,who.count==32 else{reply(conn,no);return}
   if let room=webRooms[String(route.dropFirst())]{
     if room.guest.isEmpty{room.guest=who}
     guard room.guest==who else{reply(conn,Data("null".utf8));return}
     room.packet=data
     reply(conn,room.state)
     return
   }
   guard !browserOnly,route=="/"+key else{reply(conn,no);return}
   if guest.isEmpty{guest=who}
   guard who==guest else{reply(conn,Data("null".utf8));return}
   view?.callAsyncJavaScript("return exchange(packet)",arguments:["packet":obj],in:nil,in:.page){[weak self] result in
     if case .success(let value)=result,let json=value as? String{self?.reply(conn,Data(json.utf8))}
     else{conn.cancel()}
   }
 }
 func reply(_ conn:NWConnection,_ data:Data,_ html:Bool=false){
   let header="HTTP/1.1 200 OK\r\nContent-Type: \(html ? "text/html; charset=utf-8":"application/json")\r\nAccess-Control-Allow-Origin: *\r\nCache-Control: no-store\r\nX-Frame-Options: DENY\r\nReferrer-Policy: no-referrer\r\nContent-Length: \(data.count)\r\nConnection: close\r\n\r\n"
   conn.send(content:Data(header.utf8)+data,completion:.contentProcessed{_ in conn.cancel()})
 }
}
