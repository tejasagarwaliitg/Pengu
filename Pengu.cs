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
    readonly Image sprite = Image.FromStream(Assembly.GetExecutingAssembly().GetManifestResourceStream("Pengu.png"));
    readonly Stopwatch clock = Stopwatch.StartNew();
    readonly ContextMenuStrip menu = new ContextMenuStrip();
    readonly NotifyIcon tray = new NotifyIcon();
    readonly ToolTip tip = new ToolTip();
    readonly Timer timer = new Timer();
    Point start, origin;
    bool dragged, slim, prompts, practice;
    int minutes=12;
    DateTime due, warm;
    void ResetTimer(){due=DateTime.Now.AddMinutes(minutes);}
    void Say(string message,int seconds){
        tip.Hide(this);
        var r=Screen.FromControl(this).WorkingArea;
        int x=Math.Max(r.Left,Math.Min(r.Right-340,Left+Width/2-145));
        tip.Show(message,this,x-Left,Top>r.Top+140 ? -125 : Height+3,seconds*1000);
    }
    void Add(string name,Action action){
        menu.Items.Add(name,null,delegate{clock.Restart();action();});
    }
    void Check(string text){ResetTimer();Say(text,20);}
    void Toggle(){
        if(Visible){tip.Hide(this);Hide();prompts=practice=false;}
        else {Show();clock.Restart();warm=DateTime.Now.AddMinutes(5);}
    }
    void Options(){
        clock.Restart();tip.Hide(this);menu.Items.Clear();
        Add(Visible?"Hide and stop":"Show Pengu",Toggle);
        if(Visible){
            Add(practice?"End practice":"Start practice now",delegate{
                if(practice) Toggle(); else {practice=true;ResetTimer();}
            });
            Add("A little encouragement",delegate{Say("One step at a time. You've got this.",9);});
            Add("Accepted - reset",delegate{ResetTimer();Say("Accepted! Fresh problem, fresh start.",9);});
            Add("WA - checklist",delegate{Check("WA - Wrong answer\n1. Find a failing input.\n2. Check bounds and overflow.\n3. Trace the first wrong value.");});
            Add("TLE - checklist",delegate{Check("TLE - Time limit exceeded\n1. Sum all test sizes.\n2. Count inner-loop work.\n3. Find repeated calculations.");});
            Add("Stuck - checklist",delegate{Check("Stuck\n1. Restate the goal.\n2. Brute-force a tiny case.\n3. What stays unchanged?");});
            Add("Switch problem",delegate{ResetTimer();Say("Restate the goal in your own words.",9);});
            Add(slim?"Use standard breathing":"Use Slim breathing",delegate{slim=!slim;});
            Add(prompts?"Mute timed prompts":"Enable timed prompts",delegate{prompts=!prompts;ResetTimer();});
            if(prompts)foreach(int interval in new int[]{5,8,12,15,20,25}){
                int n=interval;
                Add("Every "+n+" minutes",delegate{minutes=n;ResetTimer();});
            }
        }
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
    }
    Pengu(){
        Text="Pengu";FormBorderStyle=FormBorderStyle.None;TopMost=true;
        ShowInTaskbar=false;DoubleBuffered=true;BackColor=TransparencyKey=Color.Magenta;
        StartPosition=FormStartPosition.Manual;ClientSize=new Size(124,113);
        var r=Screen.PrimaryScreen.WorkingArea;Location=new Point(r.Right-150,r.Bottom-155);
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
        MouseUp+=delegate{if(!dragged)Options();};
        warm=DateTime.Now.AddMinutes(5);
        timer.Interval=40;timer.Tick+=delegate{
            if(!Visible)return;
            Invalidate();
            if(!practice && DateTime.Now>=warm){practice=true;ResetTimer();}
            if(practice && prompts && DateTime.Now>=due && !menu.Visible){Say("Take a breath. You've got this.",9);ResetTimer();}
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
