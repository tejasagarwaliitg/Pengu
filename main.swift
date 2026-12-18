import Carbon
import AppKit

let app = NSApplication.shared
let prompts = ["You can do it. One step at a time.", "Take a breath. You’ve got this."]
func now() -> Double { ProcessInfo.processInfo.systemUptime }
let birdWindow = NSPanel(contentRect: NSMakeRect(0,0,124,161), styleMask:[.borderless,.nonactivatingPanel], backing:.buffered, defer:false)
let bubble = NSPanel(contentRect:NSMakeRect(0,0,220,74),styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
let label = NSTextField(wrappingLabelWithString:"")
let status = NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
final class Problem {
    let name: String
    var saved = 0.0
    var start: Double?
    var attempts = 0
    var solved = false
    var reminder = 0
    init(_ number: Int, contest: Bool) {
        guard contest else { name = ""; return }
        name = number < 26 ? String(UnicodeScalar(65 + number)!) : "Q\(number + 1)"
    }
    func elapsed(_ time: Double) -> Double {
        saved + (start.map { time - $0 } ?? 0)
    }
    func pause(_ time: Double) {
        saved = elapsed(time)
        start = nil
    }
    func display(_ time: Double) -> String {
        let seconds = Int(elapsed(time))
        return (name.isEmpty ? "" : name + "  ") + String(format:"%02d:%02d",seconds/60,seconds%60)
    }
}

final class Bird:NSView, NSMenuDelegate {
    func menuNeedsUpdate(_ menu: NSMenu) {
        if let row = menu.item(withTitle:"Session Summary") { row.submenu = summaryMenu() }
    }
    var contest = false
    var lastVerdict: Problem?
    var automaticNext: Problem?
    var wasTiming = false

    func recordVerdict(_ problem: Problem) {
        lastVerdict = problem
        automaticNext = nil
        wasTiming = problem.start != nil
        problem.attempts += 1
    }

    func undoVerdict() {
        guard let problem = lastVerdict else { return }
        problem.attempts -= 1
        if problem.solved {
            current?.pause(now())
            if let next = automaticNext, next === history.last {
                history.removeLast()
            }
            problem.solved = false
            current = problem
            problem.start = wasTiming ? now() : nil
        }
        lastVerdict = nil
        automaticNext = nil
        bubble.orderOut(nil)
        reset()
    }

    var history = [Problem]()
    var current: Problem?
    var visibility = 0
    var hints = false
    let milestones = [(600.0,"Try a small example."),(1200,"Are you making progress or repeating yourself?"),(1800,"Would switching problems help?"),(2700,"Would a hint help?")]

    func selectProblem(_ target: Problem? = nil) {
        automaticNext = nil
        let time = now()
        current?.pause(time)
        let problem = target ?? Problem(history.count, contest: contest)
        if target == nil { history.append(problem) }
        current = problem
        problem.start = time
        reset()
    }
    let pauseBox = NSRect(x:6,y:27,width:30,height:20)
    func showClock() {
        guard let problem = current, visibility != 2,
              visibility == 1 || birdWindow.frame.contains(NSEvent.mouseLocation) else { return }
        let value = (contest && problem.start == nil ? "Ⅱ " : "") + problem.display(now())
        let text = NSAttributedString(string:value,attributes:[
            .font:NSFont.monospacedDigitSystemFont(ofSize:12,weight:.medium),
            .foregroundColor:NSColor(white:0.9,alpha:1)])
        let box = NSRect(x:6,y:27,width:112,height:20)
        NSColor(white:0.1,alpha:0.85).setFill()
        NSBezierPath(roundedRect:box,xRadius:9,yRadius:9).fill()
        if !contest {
            let icon = NSAttributedString(string:problem.start == nil ? "▶" : "Ⅱ",attributes:[
                .font:NSFont.systemFont(ofSize:12,weight:.bold),
                .foregroundColor:NSColor(red:0.34,green:0.91,blue:0.76,alpha:1)])
            icon.draw(at:NSPoint(x:pauseBox.midX-icon.size().width/2,y:pauseBox.midY-icon.size().height/2))
        }
        let center = contest ? box.midX : box.midX + pauseBox.width/2
        text.draw(at:NSPoint(x:center-text.size().width/2,y:box.midY-text.size().height/2))
    }
    func summaryMenu() -> NSMenu {
        let summary = NSMenu()
        for (index,problem) in history.enumerated() {
            let canReturn = running && current !== problem && !problem.solved
            let state = problem.solved ? "AC" : (canReturn ? "Resume" : (current === problem ? "Current" : "Unsolved"))
            let title = "\(problem.display(now())) · \(problem.attempts) attempts · \(state)"
            let row = summary.addItem(withTitle:title,action:canReturn ? #selector(choose(_:)) : nil,keyEquivalent:"")
            row.target = self
            row.tag = 1000 + index
        }
        if history.isEmpty { summary.addItem(withTitle:"No questions timed yet",action:nil,keyEquivalent:"") }
        return summary
    }
    var minutes = UserDefaults.standard.integer(forKey:"minutes")
    var slowBreathing = UserDefaults.standard.bool(forKey:"slowBreathing")
    var inhaleSeconds: Double { slowBreathing ? 6 : 5 }
    var exhaleSeconds: Double { slowBreathing ? 7 : 5 }
    var breathStart = now()
    func setBreathing(_ slow: Bool) {
        slowBreathing = slow
        UserDefaults.standard.set(slow, forKey:"slowBreathing")
        breathStart = now()
    }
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
        let point = convert(event.locationInWindow,from:nil)
        if !contest && current != nil && visibility != 2 && pauseBox.contains(point) {
            breathStart = now()
            act(10)
            return
        }
        if running && point.y < 26 {
            if current == nil {
                if abs(point.x - 62) <= 18 { breathStart = now(); act(13); bubble.orderOut(nil) }
            } else if point.x < 49 {
                breathStart = now()
                act(1)
            } else {
                let verdicts = NSMenu()
                for (title,tag) in [("Wrong answer",2),("Time limit exceeded",8)] {
                    let row = verdicts.addItem(withTitle:title,action:#selector(choose(_:)),keyEquivalent:"")
                    row.tag = tag
                    row.target = self
                }
                verdicts.popUp(positioning:nil,at:point,in:self)
            }
            return
        }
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
    func endSession() {
        current?.pause(now())
        current = nil
        lastVerdict = nil
        automaticNext = nil
        running = false; quiet = true; countdown = nil
        due = .infinity; status.button?.title = "🐧"
        bubble.orderOut(nil)
        needsDisplay = true
        status.menu = menuList()
    }
    func hidePet() {
        endSession()
        birdWindow.orderOut(nil)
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
        if let problem = current, problem.start != nil, !bubble.isVisible {
            while problem.reminder < milestones.count && problem.elapsed(now()) >= milestones[problem.reminder].0 {
                let message = milestones[problem.reminder].1
                problem.reminder += 1
                if hints { say(message); break }
            }
        }
        if running && (current == nil || current?.start != nil) && !quiet && !bubble.isVisible && now()>=due {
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
        case 0,14:
            if running && n == 0 { endSession(); return }
            if running && !history.isEmpty { return }
            contest = n == 14
            if !birdWindow.isVisible { breathStart = now() }
            countdown = nil; status.button?.title = "🐧"
            birdWindow.orderFrontRegardless()
            running = true; quiet = false
            history.removeAll()
            reset()
        case 1:
            if let problem = current {
                recordVerdict(problem)
                problem.solved = true
                problem.pause(now())
                current = nil
                if contest {
                    selectProblem()
                    automaticNext = current
                } else { reset() }
            } else { reset() }
            say("Accepted! Take a breath. Fresh problem, fresh start.")
        case 2,3,8:
            if n != 3, let problem = current { recordVerdict(problem) }
            let checks = [
                2: "WA · Wrong answer\n1. Find a failing input.\n2. Check bounds and overflow.\n3. Trace the first wrong value.",
                3: "Stuck\n1. Restate the goal.\n2. Brute-force a tiny case.\n3. What stays unchanged?",
                8: "TLE · Time limit exceeded\n1. Sum all test sizes.\n2. Count inner-loop work.\n3. Find repeated calculations."
            ]
            say(checks[n]!)
            hideAt = now()+20
            due = now()+Double(minutes*60)

        case 4: if running { selectProblem() }; say("Fresh start. Restate the goal in your own words.")
        case 5:
            quiet.toggle(); reset()
            if quiet {bubble.orderOut(nil)} else {say("Prompts resumed.")}
        case 6: app.terminate(nil)
        case 7: togglePet()
        case 9: say("You can do it. One step at a time.")
        case 13: if running && current == nil { selectProblem() }
        case 15:
            if let problem = current {
                problem.saved = 0
                problem.start = now()
                problem.reminder = 0
                automaticNext = nil
                bubble.orderOut(nil)
                reset()
            }
        case 16: undoVerdict()
        case 17,18: setBreathing(n == 18)
        case 19...21: visibility = n-19
        case 10:
            if let problem = current {
                if problem.start == nil { problem.start = now(); reset() }
                else { problem.pause(now()) }
            }
        case 11: visibility = (visibility + 1) % 3
        case 12: hints.toggle()
        case 1000...:
            if running && history.indices.contains(n-1000) && !history[n-1000].solved {
                selectProblem(history[n-1000])
            }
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
        m.delegate = self
        m.minimumWidth = 280
        func item(_ name:String,_ n:Int,_ key:String = "", in parent:NSMenu? = nil) {
            let i = (parent ?? m).addItem(withTitle:name,action:#selector(choose(_:)),keyEquivalent:key)
            i.target = self; i.tag = n
            if n == 100+minutes || (n == 17 && !slowBreathing) || (n == 18 && slowBreathing) {i.state = .on}
        }
        // Session actions
        item(birdWindow.isVisible ? "Hide and stop" : "5 min warm-up    ⌃⌥⌘P",7)
        item(running ? (contest ? "End Contest" : "End Practice") : "Start Practice",0,"p")
        if !running || (!contest && history.isEmpty) { item("Start Contest",14,"c") }
        if running && current == nil { item("Start question",13,"a") }
        if current != nil {
            item("Restart Timer",15,"r")
            item(current?.start == nil ? "Resume stopwatch" : "Pause stopwatch",10)
        }
        if birdWindow.isVisible {
            item("Stuck",3,"s")
            if current != nil {
                item("Switch Problem",4,"n")
                item("Accepted",1,"a")
                item("WA · checklist",2,"w")
                item("TLE · checklist",8,"t")
            }
        }
        if lastVerdict != nil { item("Undo Last Verdict",16,"z") }

        m.addItem(.separator())
        // Session summary
        m.addItem(withTitle:"Session Summary",action:nil,keyEquivalent:"").submenu = summaryMenu()

        m.addItem(.separator())
        // Breathing settings (native submenu opens only on hover or selection)
        let breathing = NSMenu()
        item("Standard · 5s in / 5s out",17,in:breathing)
        item("Slow (Slim) · 6s in / 7s out",18,in:breathing)
        m.addItem(withTitle:"Breathing Pattern",action:nil,keyEquivalent:"").submenu = breathing

        m.addItem(.separator())
        // Encouragement, reminders and visibility
        if birdWindow.isVisible {
            item("A little encouragement",9,"e")
            item(hints ? "Disable problem reminders" : "Enable problem reminders",12)
            if running { item(quiet ? "Enable timed encouragement" : "Focus · mute prompts",5,"f") }
            let times = NSMenu()
            for v in [5,8,12,15,20,25] {
                item("Every \(v) minutes",100+v,in:times)
            }
            m.addItem(withTitle:"Select Time",action:nil,keyEquivalent:"").submenu = times
        }
        let timer = NSMenu()
        item("Always on",20,in:timer)
        item("Appear on hover",19,in:timer)
        item("Hidden",21,in:timer)
        timer.item(withTag:19+visibility)?.state = .on
        m.addItem(withTitle:"Timer Visibility",action:nil,keyEquivalent:"").submenu = timer
        m.addItem(.separator())
        item("Quit Pengu",6,"q")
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
        scale.translateX(by:0,yBy:48)
        scale.scale(by:bounds.width/108)
        scale.concat()
        let t = NSAffineTransform()
        let clock = now()
        let period = inhaleSeconds + exhaleSeconds
        let seconds = max(0, clock - breathStart).truncatingRemainder(dividingBy:period)
        let part = seconds < inhaleSeconds ? seconds/inhaleSeconds : (period-seconds)/exhaleSeconds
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
        showClock()
        if running {
            func control(_ title:String, _ x:CGFloat, _ width:CGFloat, _ color:NSColor) {
                let box = NSRect(x:x,y:1,width:width,height:23)
                color.setFill()
                NSBezierPath(roundedRect:box,xRadius:11.5,yRadius:11.5).fill()
                let label = NSAttributedString(string:title,attributes:[.font:NSFont.systemFont(ofSize:11,weight:.bold),.foregroundColor:ink])
                label.draw(at:NSPoint(x:box.midX-label.size().width/2,y:box.midY-label.size().height/2))
            }
            if current == nil { control("▶",50.5,23,mint) }
            else {
                control("AC",3,43,mint)
                control("WA/TLE",51,70,gold)
            }
        }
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
    let originalBreathing = bird.slowBreathing
    bird.act(18)
    precondition(bird.inhaleSeconds == 6 && bird.exhaleSeconds == 7)
    precondition(bird.menuList().item(withTitle:"Breathing Pattern")?.submenu?.item(withTag:18)?.state == .on)
    bird.act(17)
    precondition(bird.inhaleSeconds == 5 && bird.exhaleSeconds == 5)
    precondition(bird.menuList().item(withTitle:"Breathing Pattern")?.submenu?.item(withTag:17)?.state == .on)
    bird.setBreathing(originalBreathing)
    bird.act(0); precondition(!bird.quiet && bird.current == nil); bird.act(13); bird.due = 0; bird.tick(); precondition(bird.index == 1)
    bird.act(5); bird.due = 0; bird.tick(); precondition(!bubble.isVisible)
    bird.act(5); bird.act(2); precondition(label.stringValue.contains("failing"))
    for tag in [2,3,8] {
        bird.act(tag)
        precondition(label.stringValue.split(separator:"\n").count == 4)
        precondition(label.frame.height >= label.intrinsicContentSize.height)
        precondition(bubble.contentView!.bounds.contains(label.frame))
    }
    bird.act(1); precondition(bird.current == nil && bird.history.count == 1 && bird.history[0].solved); precondition(bird.index == 0 && bird.due > now())
    bird.act(13)
    let second = bird.current!
    second.start = now()-65
    bird.act(10)
    precondition(second.start == nil && second.display(now()) == "01:05")
    bird.act(10)
    bird.act(4)
    precondition(second.start == nil && bird.current!.name.isEmpty)
    bird.act(1001)
    precondition(bird.current === second && second.saved >= 65 && second.start != nil)
    precondition(bird.history[0].attempts == 4 && bird.summaryMenu().items.count == 3)
    bird.act(0); bird.due = 0; bird.tick(); precondition(bird.index == 0)
    precondition(birdWindow.isVisible && !bird.running && bird.current == nil && !bird.history.isEmpty)
    bird.act(14)
    precondition(bird.contest && bird.current == nil && !bird.quiet)
    bird.act(13)
    let original = bird.current!
    precondition(original.display(now()).hasPrefix("A  "))
    original.start = now()-42
    bird.act(2)
    precondition(original.attempts == 1 && original.elapsed(now()) >= 42)
    bird.act(16)
    precondition(original.attempts == 0)
    bird.act(1)
    precondition(original.solved && bird.current!.name == "B" && bird.current!.start != nil)
    bird.act(16)
    precondition(bird.history.count == 1 && bird.current === original && !original.solved && original.elapsed(now()) >= 42)
    bird.act(8)
    bird.act(15)
    precondition(original.elapsed(now()) < 1 && original.attempts == 1)
    bird.act(0)
    bird.act(0)
    bird.act(13)
    bird.act(1)
    precondition(bird.current == nil && !bird.contest && !bird.quiet)
    bird.act(16)
    precondition(bird.current?.name == "" && bird.current?.start != nil)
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
