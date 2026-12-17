import Carbon
import AppKit

let app = NSApplication.shared
let prompts = ["You can do it. One step at a time.", "Take a breath. You’ve got this."]
func now() -> Double { ProcessInfo.processInfo.systemUptime }
let birdWindow = NSPanel(contentRect: NSMakeRect(0,0,124,113), styleMask:[.borderless,.nonactivatingPanel], backing:.buffered, defer:false)
let bubble = NSPanel(contentRect:NSMakeRect(0,0,220,74),styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
let label = NSTextField(wrappingLabelWithString:"")
let status = NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
final class Bird:NSView {
    var minutes = UserDefaults.standard.integer(forKey:"minutes")
    var breathStart = now()
    var running = false, quiet = true, blink = false
    var due = Double.infinity, hideAt = 0.0, nodStart = -10.0
    var index = 0
    var start = NSPoint.zero, origin = NSPoint.zero
    var dragged = false
    override func acceptsFirstMouse(for event:NSEvent?) -> Bool { true }
    override func mouseDown(with event:NSEvent) {
        start = NSEvent.mouseLocation
        origin = birdWindow.frame.origin
        dragged = false
    }
    override func mouseDragged(with event:NSEvent) {
        let p = NSEvent.mouseLocation
        let x = p.x-start.x, y = p.y-start.y
        if hypot(x,y) < 4 && !dragged {return}
        dragged = true
        bubble.orderOut(nil)
        let r = NSScreen.screens.first{$0.frame.contains(p)}?.visibleFrame ?? NSScreen.main!.visibleFrame
        birdWindow.setFrameOrigin(NSPoint(x:max(r.minX,min(r.maxX-birdWindow.frame.width,origin.x+x)),y:max(r.minY,min(r.maxY-birdWindow.frame.height,origin.y+y))))
    }
    override func mouseUp(with event:NSEvent) {
        if dragged {return}
        openOptions()
    }
    override func rightMouseDown(with event:NSEvent) { openOptions() }
    func openOptions() {
        breathStart = now()
        needsDisplay = true
        displayIfNeeded()
        bubble.orderOut(nil)
        let menu = menuList()
        let size = menu.size
        let r = (birdWindow.screen ?? NSScreen.main)!.visibleFrame.insetBy(dx:12,dy:12)
        let f = birdWindow.frame
        let x = f.maxX + 8 + size.width <= r.maxX ? f.maxX + 8 : f.minX - size.width - 8
        let top = min(r.maxY,max(r.minY + size.height,f.midY + size.height/2))
        menu.popUp(positioning:nil,at:NSPoint(x:max(r.minX,x),y:top),in:nil)
    }
    func say(_ text:String) {
        nodStart = now()
        let r = (birdWindow.screen ?? NSScreen.main)!.visibleFrame
        label.stringValue = text
        let f = birdWindow.frame
        let width = min(310, r.width - 24)
        let height = ceil(label.cell!.cellSize(forBounds:NSMakeRect(0,0,width-32,10000)).height)+4
        let h = height + 24
        let x = max(r.minX,min(r.maxX-width,f.midX-width/2))
        let y = f.maxY+h+6 <= r.maxY ? f.maxY+6 : f.minY-h-6
        bubble.setFrame(NSMakeRect(x,max(r.minY,y),width,h),display:false)
        label.frame = NSMakeRect(16,12,width-32,height)
        bubble.orderFrontRegardless()
        hideAt = now()+9
    }
    func reset() {due = now()+Double(minutes*60); index = 0}
    var countdown: Double?
    func hidePet() {
        running = false; quiet = true; countdown = nil
        due = .infinity; status.button?.title = "🐧"
        bubble.orderOut(nil); birdWindow.orderOut(nil)
        status.menu = menuList()
    }
    func togglePet() {
        if birdWindow.isVisible { hidePet(); return }
        birdWindow.orderFrontRegardless()
        breathStart = now()
        countdown = now()+300
        needsDisplay = true
        tick()
        nodStart = now()
        status.menu = menuList()
    }
    func tick() {
        if let deadline = countdown, now() >= deadline { act(0) }
        if bubble.isVisible && now()>=hideAt {bubble.orderOut(nil)}
        if running && !quiet && now()>=due {
            say(prompts[index]); index = (index+1)%prompts.count
            due = now()+Double(minutes*60)
        }
        let closing = now().truncatingRemainder(dividingBy:4)<0.16
        if birdWindow.isVisible {
            blink = closing
            
            needsDisplay = true
        }
    }
    @objc func choose(_ sender:NSMenuItem) {
        // Only user actions reset breathing, never a scheduled reminder.
        breathStart = now()
        act(sender.tag)
        needsDisplay = true
    }
    func act(_ n:Int) {
        switch n {
        case 0:
            if running {hidePet(); return}
            if !birdWindow.isVisible { breathStart = now() }
            countdown = nil; status.button?.title = "🐧"
            birdWindow.orderFrontRegardless()
            running = true; quiet = true; reset()
        case 1:
            reset()
            say("Accepted! Take a breath. Fresh problem, fresh start.")
        case 2,3,8:
            let checks = [
                2: "WA · Wrong answer\n1. Find a failing input.\n2. Check bounds and overflow.\n3. Trace the first wrong value.",
                3: "Stuck\n1. Restate the goal.\n2. Brute-force a tiny case.\n3. What stays unchanged?",
                8: "TLE · Time limit exceeded\n1. Sum all test sizes.\n2. Count inner-loop work.\n3. Find repeated calculations."
            ]
            say(checks[n]!)
            hideAt = now()+20
            due = now()+Double(minutes*60)

        case 4: reset(); say("Fresh start. Restate the goal in your own words.")
        case 5:
            quiet.toggle(); reset()
            if quiet {bubble.orderOut(nil)} else {say("Prompts resumed.")}
        case 6: app.terminate(nil)
        case 7: togglePet()
        case 9: say("You can do it. One step at a time.")
        default:
            minutes = n-100
            UserDefaults.standard.set(minutes,forKey:"minutes"); reset()
            say("Reminder interval set to \(minutes) minutes.")
        }
        needsDisplay = true
        status.menu = menuList()
    }
    func menuList()->NSMenu {
        let m = NSMenu()
        m.minimumWidth = 280
        func item(_ name:String,_ n:Int,_ key:String = "") {
            let i = m.addItem(withTitle:name,action:#selector(choose(_:)),keyEquivalent:key)
            i.target = self; i.tag = n
            if n == 100+minutes {i.state = .on}
        }
        item(birdWindow.isVisible ? "Hide and stop" : "5 min warm-up    ⌃⌥⌘P",7)
        item(running ? "End practice":"Start practice now",0,"p")
        if birdWindow.isVisible {
        item("A little encouragement",9,"e")
        item("Accepted · reset",1,"a"); item("WA · checklist",2,"w"); item("TLE · checklist",8,"t")
        item("Stuck · checklist",3,"s"); item("Switch problem",4,"n")
        if running {item(quiet ? "Enable timed encouragement":"Focus · mute prompts",5,"f")}
        m.addItem(.separator())
        if !quiet {
        for v in [5,8,12,15,20,25] { item("Every \(v) minutes",100+v) }
        }
        }; m.addItem(.separator()); item("Quit Pengu",6,"q")
        return m
    }
    override func draw(_ dirtyRect:NSRect) {
        let ink = NSColor(red:0.075,green:0.13,blue:0.22,alpha:1)
        let mint = NSColor(red:0.34,green:0.91,blue:0.76,alpha:1)
        let gold = NSColor(red:1,green:0.65,blue:0.16,alpha:1)
        func oval(_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ c:NSColor){
            c.setFill();NSBezierPath(ovalIn:NSMakeRect(x,y,w,h)).fill()
        }
        func pill(_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ c:NSColor){
            c.setFill();NSBezierPath(roundedRect:NSMakeRect(x,y,w,h),xRadius:h/2,yRadius:h/2).fill()
        }
        NSGraphicsContext.saveGraphicsState()
        let scale = NSAffineTransform()
        scale.scale(by:bounds.width/108)
        scale.concat()
        let t = NSAffineTransform()
        let clock = now()
        let seconds = max(0, clock - breathStart).truncatingRemainder(dividingBy:10)
        let part = seconds < 5 ? seconds/5 : (10-seconds)/5
        let fill = 0.5 - 0.5*cos(.pi*part)
        let elapsed = clock - nodStart
        let nod = elapsed >= 0 && elapsed < 1.2 ? pow(sin(.pi*elapsed/1.2),2) : 0
        let smile = elapsed >= 0 && elapsed < 1.35
        t.translateX(by:54,yBy:2)
        t.scaleX(by:0.928,yBy:0.986)
        t.translateX(by:-54,yBy:-27)
        t.concat()
        // Keep contact with the ground while weight shifts through the feet.
        let breath = fill - 0.5
        let lift = 6.4 * breath
        let expansion = 3.6 * breath
        for side in [-1.0,1.0] {
            oval(41+side*(16+0.6*breath),27,26,11+breath,gold)
            NSGraphicsContext.saveGraphicsState()
            let wing = NSAffineTransform()
            wing.translateX(by:54+side*(26+expansion),yBy:70+lift*0.87)
            wing.rotate(byDegrees:side*(5+8*breath))
            wing.concat()
            oval(side*4-9.5,-26,19,33,ink)
            NSGraphicsContext.restoreGraphicsState()
        }
        oval(20-expansion,31,68+2*expansion,78+lift,ink)
        oval(29-expansion,35,50+2*expansion,50+lift,.white)
        NSGraphicsContext.saveGraphicsState()
        let head = NSAffineTransform()
        head.translateX(by:0,yBy:lift-1.9*nod)
        head.concat()
        oval(22,56,64,54,ink)
        for x in [29.0,50] {oval(x,61,29,35,.white)}
        let closed = blink || smile
        for x in [39.0,62] {
            if closed {
                let eye = NSBezierPath()
                eye.move(to:NSPoint(x:x,y:81))
                eye.curve(to:NSPoint(x:x+7,y:81),controlPoint1:NSPoint(x:x+1,y:85),controlPoint2:NSPoint(x:x+6,y:85))
                eye.lineWidth=2;eye.lineCapStyle = .round;ink.setStroke();eye.stroke()
            } else {
                oval(x,78,7,9,ink)
                oval(x+1,83,2.6,2.6,.white)
            }
            oval(x<50 ? 32:68,72,8,4,.systemPink.withAlphaComponent(0.35))
        }
        oval(47,71,14,8,gold)
        NSGraphicsContext.restoreGraphicsState()
        pill(28-expansion,57+lift,52+2*expansion,8,mint)
        NSGraphicsContext.saveGraphicsState()

        pill(62,46+lift,9,16,mint)
        NSGraphicsContext.restoreGraphicsState()
        let radius = 4.0
        oval(54-radius,44+0.62*lift-radius,2*radius,2*radius,running ? (quiet ? gold:mint):.lightGray)
        NSGraphicsContext.restoreGraphicsState()
    }
}
app.setActivationPolicy(.accessory)
for w in [birdWindow,bubble] {
    w.isOpaque = false; w.backgroundColor = .clear; w.level = .floating
    w.hidesOnDeactivate = false; w.isReleasedWhenClosed = false
    w.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary]
}
bubble.ignoresMouseEvents = true
let card = NSView(frame:bubble.contentView!.bounds)
card.wantsLayer = true; card.layer!.cornerRadius = 16
card.layer!.backgroundColor = NSColor(red:0.075,green:0.13,blue:0.22,alpha:0.97).cgColor
label.maximumNumberOfLines = 0
label.lineBreakMode = .byWordWrapping
label.textColor = .white
label.font = .systemFont(ofSize:14,weight:.medium)
card.addSubview(label); bubble.contentView = card
let bird = Bird(frame:birdWindow.contentView!.bounds)
birdWindow.contentView = bird
let rect = NSScreen.main!.visibleFrame
birdWindow.setFrameOrigin(NSPoint(x:rect.maxX-140,y:rect.minY+38))
if bird.minutes == 0 {bird.minutes = 12}
status.button?.title = "🐧"
status.menu = bird.menuList()
if CommandLine.arguments.contains("--test") {
    precondition(!bird.running)
    bird.act(0); precondition(bird.quiet); bird.act(5); bird.due = 0; bird.tick(); precondition(bird.index == 1)
    bird.act(5); bird.due = 0; bird.tick(); precondition(!bubble.isVisible)
    bird.act(5); bird.act(2); precondition(label.stringValue.contains("failing"))
    for tag in [2,3,8] {
        bird.act(tag)
        precondition(label.stringValue.split(separator:"\n").count == 4)
        precondition(label.frame.height >= label.intrinsicContentSize.height)
        precondition(bubble.contentView!.bounds.contains(label.frame))
    }
    bird.act(1); precondition(bird.index == 0 && bird.due > now())
    bird.act(0); bird.due = 0; bird.tick(); precondition(bird.index == 0)
    print("PASS"); exit(0)
}
var hotKey: EventHotKeyRef?
let handlerResult = { () -> OSStatus in
    var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    return InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
        bird.togglePet()
        return noErr
    }, 1, &eventType, nil, nil)
}()
let registration = RegisterEventHotKey(UInt32(kVK_ANSI_P), UInt32(controlKey | optionKey | cmdKey),
    EventHotKeyID(signature:0x544C454A,id:1), GetApplicationEventTarget(),0,&hotKey)
if handlerResult != noErr || registration != noErr {
    let alert = NSAlert()
    alert.messageText = "Shortcut unavailable"
    alert.informativeText = "Use the penguin menu to start the five-minute warm-up."
    alert.runModal()
}
status.button?.toolTip = "Control Option Command P · Warm up or hide"

bird.togglePet()
RunLoop.main.add(Timer(timeInterval:0.04,repeats:true){ _ in bird.tick() },forMode:.common)
app.run()
