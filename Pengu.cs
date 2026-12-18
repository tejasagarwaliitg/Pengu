using System;
using System.Windows.Forms;
using System.Drawing;
using System.IO;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Reflection;

class Pengu : Form {
    [DllImport("user32.dll")] static extern bool RegisterHotKey(IntPtr h,int id,uint mods,uint key);
    [DllImport("user32.dll")] static extern bool UnregisterHotKey(IntPtr h,int id);
    readonly Image sprite = LoadSprite();
    static Image LoadSprite(){
        using(var stream=Assembly.GetExecutingAssembly().GetManifestResourceStream("Pengu.png"))
        using(var original=Image.FromStream(stream)){
            var image=new Bitmap(original);
            // Keep the belly button gold, preserving its original antialiased edges.
            for(int y=140;y<169;y++) for(int x=95;x<121;x++){
                Color p=image.GetPixel(x,y);
                if(p.A!=255 || p.R!=p.G || p.G!=p.B || p.R<170 || p.R==255) continue;
                double coverage=(255-p.R)/85.0;
                image.SetPixel(x,y,Color.FromArgb(255,255,
                    (int)Math.Round(255-89*coverage),(int)Math.Round(255-214*coverage)));
            }
            return image;
        }
    }
    readonly Stopwatch clock = Stopwatch.StartNew();
    readonly ContextMenuStrip menu = new ContextMenuStrip();
    readonly NotifyIcon tray = new NotifyIcon();
    readonly ToolTip tip = new ToolTip();
    readonly Timer timer = new Timer();
    class Problem {
        public readonly Stopwatch Watch = new Stopwatch();
        public string Name;
        public bool Solved;
        public int Attempts, Reminder;
        public string Display(){
            TimeSpan time = Watch.Elapsed;
            return (Name == null ? "" : Name + "  ") + ((int)time.TotalMinutes).ToString("00") + ":" + time.Seconds.ToString("00");
        }
    }
    readonly System.Collections.Generic.List<Problem> history = new System.Collections.Generic.List<Problem>();
    Problem current;
    Problem lastVerdict, automaticNext;
    bool contest, wasTiming;
    void RecordVerdict(){
        if(current==null)return;
        automaticNext=null;
        lastVerdict=current;
        wasTiming=current.Watch.IsRunning;
        current.Attempts++;
    }
    void UndoVerdict(){
        if(lastVerdict==null)return;
        lastVerdict.Attempts--;
        if(lastVerdict.Solved){
            if(current!=null)current.Watch.Stop();
            if(automaticNext!=null)history.Remove(automaticNext);
            current=lastVerdict;
            current.Solved=false;
            if(wasTiming)current.Watch.Start();
        }
        lastVerdict=automaticNext=null;
        ResetTimer();
    }
    int visibility;
    bool reminders;
    readonly int[] thresholds = {10,20,30,45};
    readonly string[] messages = {"Try a small example.","Are you making progress or repeating yourself?","Would switching problems help?","Would a hint help?"};
    DateTime tipUntil;
    void SelectProblem(Problem target){
        automaticNext=null;
        if(current!=null) current.Watch.Stop();
        if(target==null){
            target=new Problem();
            if(contest) target.Name=history.Count<26 ? ((char)('A'+history.Count)).ToString() : "Q"+(history.Count+1);
            history.Add(target);
        }
        current=target;
        current.Watch.Start();
        ResetTimer();
    }
    void StartSession(bool isContest){
        contest=isContest;
        lastVerdict=automaticNext=null;
        practice=true;
        history.Clear();
        prompts=true;
        ResetTimer();
    }
    readonly Rectangle pauseBox = new Rectangle(6,114,30,20);
    void ToggleStopwatch(){
        if(current.Watch.IsRunning) current.Watch.Stop();
        else {current.Watch.Start();ResetTimer();}
    }
    void TimerOptions(){
        if(current!=null){
            Add("Restart Timer",delegate{
                automaticNext=null;
                current.Watch.Restart();
                current.Reminder=0;
                ResetTimer();
            });
            Add(current.Watch.IsRunning?"Pause stopwatch":"Resume stopwatch",ToggleStopwatch);
        }
    }
    void SummaryOptions(){
        var summary=new ToolStripMenuItem("Session Summary");
        if(history.Count==0)summary.DropDownItems.Add("No questions timed yet").Enabled=false;
        foreach(Problem problem in history){
            Problem row=problem;
            bool resume=practice && row!=current && !row.Solved;
            string state=row.Solved?"AC":resume?"Resume":row==current?"Current":"Unsolved";
            var entry=summary.DropDownItems.Add(row.Display()+" · "+row.Attempts+" attempts · "+state);
            entry.Enabled=resume;
            if(resume)entry.Click+=delegate{clock.Restart();SelectProblem(row);};
        }
        menu.Items.Add(summary);
    }
    Point start, origin;
    bool dragged, slim, prompts, practice;
    int minutes=12;
    DateTime due, warm;
    void ResetTimer(){due=DateTime.Now.AddMinutes(minutes);}
    void Say(string message,int seconds){
        tip.Hide(this);
        tipUntil=DateTime.Now.AddSeconds(seconds);
        var r=Screen.FromControl(this).WorkingArea;
        int x=Math.Max(r.Left,Math.Min(r.Right-340,Left+Width/2-145));
        tip.Show(message,this,x-Left,Top>r.Top+140 ? -125 : Height+3,seconds*1000);
    }
    void Add(string name,Action action){
        menu.Items.Add(name,null,delegate{clock.Restart();action();});
    }
    void Check(string text){ResetTimer();Say(text,20);}
    void EndSession(){
        if(current!=null)current.Watch.Stop();
        current=null;
        lastVerdict=automaticNext=null;
        prompts=practice=false;
        warm=DateTime.MaxValue;
        tip.Hide(this);
        Invalidate();
    }
    void Toggle(){
        if(Visible){EndSession();Hide();}
        else {Show();clock.Restart();warm=DateTime.Now.AddMinutes(5);}
    }
    void AddVerdicts(){
            Add("WA - checklist",delegate{RecordVerdict();Check("WA - Wrong answer\n1. Find a failing input.\n2. Check bounds and overflow.\n3. Trace the first wrong value.");});
            Add("TLE - checklist",delegate{RecordVerdict();Check("TLE - Time limit exceeded\n1. Sum all test sizes.\n2. Count inner-loop work.\n3. Find repeated calculations.");});
    }
    void AcceptQuestion(){
        if(current==null)return;
        RecordVerdict();
        current.Watch.Stop();
        current.Solved=true;
        current=null;
        if(contest){
            SelectProblem(null);
            automaticNext=current;
        }
        ResetTimer();
        Say("Accepted! Take a breath.",9);
    }
    void ControlClick(MouseEventArgs e){
        if(dragged)return;
        if(!contest && current!=null && visibility!=2 && e.Button==MouseButtons.Left && pauseBox.Contains(e.Location)){
            clock.Restart();
            ToggleStopwatch();
            return;
        }
        if(!practice || e.Y<136 || e.Button!=MouseButtons.Left){Options();return;}
        clock.Restart();
        tip.Hide(this);
        if(current==null){SelectProblem(null);return;}
        if(e.X<49){AcceptQuestion();return;}
        menu.Items.Clear();
        AddVerdicts();
        menu.Show(Cursor.Position);
    }
    void Options(){
        clock.Restart();tip.Hide(this);menu.Items.Clear();
        Add(Visible?"Hide and stop":"Show Pengu",Toggle);
        if(Visible){
            if(!practice || (!contest && history.Count==0))
                Add("Start Contest",delegate{StartSession(true);});
            Add(practice?(contest?"End Contest":"End Practice"):"Start Practice",delegate{
                if(practice) EndSession(); else {StartSession(false);}
            });
            if(practice && current==null)Add("Start question",delegate{SelectProblem(null);});
            TimerOptions();
            Add("Stuck",delegate{Check("Stuck\n1. Restate the goal.\n2. Brute-force a tiny case.\n3. What stays unchanged?");});
            if(current!=null){
                Add("Switch Problem",delegate{if(practice)SelectProblem(null);ResetTimer();Say("Restate the goal in your own words.",9);});
                Add("Accepted",AcceptQuestion);
                AddVerdicts();
            }
            if(practice && lastVerdict!=null)Add("Undo Last Verdict",UndoVerdict);
        }
        menu.Items.Add(new ToolStripSeparator());
        SummaryOptions();
        menu.Items.Add(new ToolStripSeparator());
        var breathing = new ToolStripMenuItem("Breathing Pattern");
        var standard = new ToolStripMenuItem("Standard - 5s in / 5s out");
        standard.Checked = !slim;
        standard.Click += delegate{slim=false;clock.Restart();};
        var slow = new ToolStripMenuItem("Slow (Slim) - 6s in / 7s out");
        slow.Checked = slim;
        slow.Click += delegate{slim=true;clock.Restart();};
        breathing.DropDownItems.Add(standard);
        breathing.DropDownItems.Add(slow);
        menu.Items.Add(breathing);
        menu.Items.Add(new ToolStripSeparator());
        if(Visible){
            Add("A little encouragement",delegate{Say("One step at a time. You've got this.",9);});
            Add(reminders?"Disable problem reminders":"Enable problem reminders",delegate{reminders=!reminders;});
            if(practice)Add(prompts?"Focus - mute prompts":"Enable timed encouragement",delegate{prompts=!prompts;ResetTimer();});
            var times=new ToolStripMenuItem("Select Time");
            foreach(int interval in new int[]{5,8,12,15,20,25}){
                int n=interval;
                var option=new ToolStripMenuItem("Every "+n+" minutes");
                option.Checked=minutes==n;
                option.Click+=delegate{clock.Restart();minutes=n;ResetTimer();};
                times.DropDownItems.Add(option);
            }
            menu.Items.Add(times);
        }
        var timerVisibility=new ToolStripMenuItem("Timer Visibility");
        foreach(int mode in new int[]{1,0,2}){
            int n=mode;
            var option=new ToolStripMenuItem(new string[]{"Appear on hover","Always on","Hidden"}[n]);
            option.Checked=visibility==n;
            option.Click+=delegate{clock.Restart();visibility=n;};
            timerVisibility.DropDownItems.Add(option);
        }
        menu.Items.Add(timerVisibility);
        menu.Items.Add(new ToolStripSeparator());
        Add("Quit Pengu",Close);
        menu.Show(Cursor.Position);
    }
    protected override void WndProc(ref Message m){
        if(m.Msg==0x312){Toggle();return;}
        base.WndProc(ref m);
    }
    protected override void OnPaint(PaintEventArgs e){
        double period=slim?13:10, inhale=slim?6:5;
        double t=clock.Elapsed.TotalSeconds%period;
        double phase=t<inhale?t/inhale:(period-t)/(period-inhale);
        int rise=(int)Math.Round(4*(1-Math.Cos(Math.PI*phase)));
        e.Graphics.DrawImage(sprite,0,8-rise,124,105+rise);
        if(practice){
            if(current==null){
                e.Graphics.FillEllipse(Brushes.MediumSpringGreen,50,137,24,24);
                e.Graphics.FillPolygon(Brushes.MidnightBlue,new Point[]{new Point(59,143),new Point(59,155),new Point(68,149)});
            }else{
                DrawButton(e.Graphics,"AC",new Rectangle(3,137,43,23),Brushes.MediumSpringGreen);
                DrawButton(e.Graphics,"WA/TLE",new Rectangle(51,137,70,23),Brushes.Orange);
            }
        }
        if(current!=null && (visibility==1 || (visibility==0 && Bounds.Contains(Cursor.Position)))){
            var box=new Rectangle(6,114,112,20);
            e.Graphics.FillRectangle(Brushes.MidnightBlue,box);
            if(!contest){
                TextRenderer.DrawText(e.Graphics,current.Watch.IsRunning?"Ⅱ":"▶",Font,pauseBox,Color.MediumSpringGreen,
                    TextFormatFlags.HorizontalCenter|TextFormatFlags.VerticalCenter);
                box.X+=pauseBox.Width;
                box.Width-=pauseBox.Width;
            }
            string value=(contest && !current.Watch.IsRunning?"II ":"")+current.Display();
            TextRenderer.DrawText(e.Graphics,value,Font,box,Color.Gainsboro,
                TextFormatFlags.HorizontalCenter|TextFormatFlags.VerticalCenter);
        }
    }
    void DrawButton(Graphics graphics,string title,Rectangle rect,Brush brush){
        graphics.FillRectangle(brush,rect);
        TextRenderer.DrawText(graphics,title,Font,rect,Color.MidnightBlue,
            TextFormatFlags.HorizontalCenter|TextFormatFlags.VerticalCenter);
    }
    Pengu(){
        Text="Pengu";FormBorderStyle=FormBorderStyle.None;TopMost=true;
        ShowInTaskbar=false;DoubleBuffered=true;BackColor=TransparencyKey=Color.Magenta;
        StartPosition=FormStartPosition.Manual;ClientSize=new Size(124,161);
        var r=Screen.PrimaryScreen.WorkingArea;Location=new Point(r.Right-150,r.Bottom-175);
        tray.Icon=Icon.ExtractAssociatedIcon(Application.ExecutablePath);
        tray.Text="Pengu";tray.Visible=true;tray.MouseClick+=delegate{Options();};
        MouseDown+=delegate{start=Cursor.Position;origin=Location;dragged=false;};
        MouseMove+=delegate(object sender,MouseEventArgs e){
            if(e.Button!=MouseButtons.Left)return;
            var p=Cursor.Position;int dx=p.X-start.X,dy=p.Y-start.Y;
            if(!dragged && Math.Abs(dx)+Math.Abs(dy)<4)return;
            dragged=true;tip.Hide(this);
            var a=Screen.FromPoint(p).WorkingArea;
            Location=new Point(Math.Max(a.Left,Math.Min(a.Right-Width,origin.X+dx)),
                Math.Max(a.Top,Math.Min(a.Bottom-Height,origin.Y+dy)));
        };
        MouseUp+=delegate(object sender,MouseEventArgs e){ControlClick(e);};
        warm=DateTime.Now.AddMinutes(5);
        timer.Interval=40;timer.Tick+=delegate{
            if(!Visible)return;
            Invalidate();
            if(!practice && DateTime.Now>=warm){StartSession(false);}
            if(!practice || menu.Visible || DateTime.Now<tipUntil)return;
            if(current==null){
                if(prompts && DateTime.Now>=due){Say("Take a breath. You've got this.",9);ResetTimer();}
                return;
            }
            if(!current.Watch.IsRunning)return;
            while(current.Reminder<thresholds.Length && current.Watch.Elapsed.TotalMinutes>=thresholds[current.Reminder]){
                string message=messages[current.Reminder++];
                if(reminders){Say(message,9);return;}
            }
            if(prompts && DateTime.Now>=due){Say("Take a breath. You've got this.",9);ResetTimer();}
        };
        timer.Start();
        Shown+=delegate{if(!RegisterHotKey(Handle,1,0x4007,0x50))Say("Shortcut unavailable. Use the tray icon.",9);};
        FormClosed+=delegate{UnregisterHotKey(Handle,1);tray.Dispose();timer.Dispose();tip.Dispose();sprite.Dispose();};
    }
    [STAThread] static void Main(string[] args){
        Application.EnableVisualStyles();
        if(args.Length==1 && args[0]=="--test"){using(var p=new Pengu()){if(p.sprite.Width!=216)throw new InvalidDataException();}return;}
        Application.Run(new Pengu());
    }
}
