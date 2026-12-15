param([string]$ReadyFile = '')
# Windows 10 / Windows PowerShell 5.1. No registry or startup changes.
# Right-click either tray icon and choose Exit to close both.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
if (-not ('GoltashResourceTrayV5' -as [type])) {
Add-Type -ReferencedAssemblies 'System.dll','System.Drawing.dll','System.Windows.Forms.dll' -TypeDefinition @'
using System;
using System.Drawing;
using System.Windows.Forms;
using System.Runtime.InteropServices;

public sealed class GoltashResourceTrayV5 : ApplicationContext {
    [StructLayout(LayoutKind.Sequential)] struct MEM {
        public uint Size, Load;
        public ulong TotalPhys, AvailPhys, TotalPageFile, AvailPageFile, TotalVirtual, AvailVirtual, AvailExtendedVirtual;
    }
    [DllImport("kernel32.dll")] static extern bool GetSystemTimes(out ulong idle,out ulong kernel,out ulong user);
    [DllImport("kernel32.dll")] static extern bool GlobalMemoryStatusEx(ref MEM mem);
    readonly NotifyIcon cpu = new NotifyIcon(), ram = new NotifyIcon();
    readonly Timer timer = new Timer();
    readonly ContextMenuStrip menu = new ContextMenuStrip();
    ulong lastIdle,lastKernel,lastUser;
    bool sampled;
    string cpuValue,ramValue;
    readonly Size iconSize = SystemInformation.SmallIconSize;
    GoltashResourceTrayV5() {
        menu.Items.Add("Exit CPU + RAM monitor",null,delegate { ExitThread(); });
        cpu.ContextMenuStrip=menu; ram.ContextMenuStrip=menu;
        SetIcon(cpu,"--","CPU",Color.FromArgb(255, 115, 115),ref cpuValue);
        SetIcon(ram,"--","RAM",Color.FromArgb(100, 195, 255),ref ramValue);
        UpdateMetrics();
        timer.Interval=2000;
        timer.Tick += delegate { UpdateMetrics(); };
        timer.Start();
    }
    // Pixel glyphs are drawn directly at the tray's native resolution.
    // Avoid tiny anti-aliased fonts that become unreadable at 16 x 16.
    static string[] Glyph(char c) {
        switch(c) {
            case '0': return new string[]{"01110","11011","10001","10001","10001","10001","10001","11011","01110"};
            case '1': return new string[]{"010","110","010","010","010","010","010","010","111"};
            case '2': return new string[]{"01110","11011","00001","00001","00010","00100","01000","10000","11111"};
            case '3': return new string[]{"11110","00011","00001","00001","01110","00001","00001","00011","11110"};
            case '4': return new string[]{"00010","00110","01010","10010","10010","11111","00010","00010","00010"};
            case '5': return new string[]{"11111","10000","10000","11110","00011","00001","00001","11011","01110"};
            case '6': return new string[]{"00111","01100","11000","10000","11110","11011","10001","11011","01110"};
            case '7': return new string[]{"11111","00001","00010","00010","00100","00100","01000","01000","01000"};
            case '8': return new string[]{"01110","11011","10001","11011","01110","11011","10001","11011","01110"};
            case '9': return new string[]{"01110","11011","10001","11011","01111","00001","00011","00110","11100"};
            case '-': return new string[]{"000","000","000","000","111","000","000","000","000"};
            case 'C': return new string[]{"111","100","100","100","111"};
            case 'P': return new string[]{"110","101","110","100","100"};
            case 'U': return new string[]{"101","101","101","101","111"};
            case 'R': return new string[]{"110","101","110","101","101"};
            case 'A': return new string[]{"010","101","111","101","101"};
            case 'M': return new string[]{"101","111","111","101","101"};
            default: throw new ArgumentException("Unsupported glyph");
        }
    }
    static void DrawPixels(Graphics g,string text,int y,int w,int h,Color color) {
        int width=0;
        foreach(char c in text) width+=Glyph(c)[0].Length+1;
        width--;
        int x=(16-width)/2;
        using(SolidBrush brush=new SolidBrush(color)) {
            foreach(char c in text) {
                string[] rows=Glyph(c);
                for(int r=0;r<rows.Length;r++) for(int col=0;col<rows[r].Length;col++) {
                    if(rows[r][col]!='1') continue;
                    int left=(x+col)*w/16, right=(x+col+1)*w/16;
                    int top=(y+r)*h/16, bottom=(y+r+1)*h/16;
                    g.FillRectangle(brush,left,top,right-left,bottom-top);
                }
                x+=rows[0].Length+1;
            }
        }
    }
    // Encode an ICO with a 32-bit BGRA image and explicit transparency mask.
    static Icon CreateTransparentIcon(Bitmap b) {
        int w=b.Width,h=b.Height,maskStride=((w+31)/32)*4;
        int xorBytes=w*h*4,maskBytes=maskStride*h;
        using(System.IO.MemoryStream stream=new System.IO.MemoryStream()) {
            using(System.IO.BinaryWriter writer=new System.IO.BinaryWriter(stream)) {
                writer.Write((ushort)0); writer.Write((ushort)1); writer.Write((ushort)1);
                writer.Write((byte)w); writer.Write((byte)h); writer.Write((byte)0); writer.Write((byte)0);
                writer.Write((ushort)1); writer.Write((ushort)32);
                writer.Write(40+xorBytes+maskBytes); writer.Write(22);
                writer.Write(40); writer.Write(w); writer.Write(h*2);
                writer.Write((ushort)1); writer.Write((ushort)32);
                writer.Write(0); writer.Write(xorBytes+maskBytes);
                writer.Write(0); writer.Write(0); writer.Write(0); writer.Write(0);
                byte[] mask=new byte[maskBytes];
                for(int row=0;row<h;row++) {
                    for(int x=0;x<w;x++) {
                        Color p=b.GetPixel(x,h-1-row);
                        writer.Write(p.B); writer.Write(p.G); writer.Write(p.R); writer.Write(p.A);
                        if(p.A==0) mask[row*maskStride+x/8]|=(byte)(0x80>>(x%8));
                    }
                }
                writer.Write(mask); writer.Flush(); stream.Position=0;
                using(Icon icon=new Icon(stream,w,h)) { return (Icon)icon.Clone(); }
            }
        }
    }
    void SetIcon(NotifyIcon n,string value,string name,Color color,ref string oldValue) {
        if(value==oldValue) return;
        Icon next;
        int w=Math.Max(16,iconSize.Width), h=Math.Max(16,iconSize.Height);
        using(Bitmap b=new Bitmap(w,h,System.Drawing.Imaging.PixelFormat.Format32bppArgb)) {
            using(Graphics g=Graphics.FromImage(b)) {
                g.Clear(Color.Transparent);
                g.CompositingMode=System.Drawing.Drawing2D.CompositingMode.SourceCopy;
                DrawPixels(g,value,0,w,h,color);
                DrawPixels(g,name,10,w,h,Color.FromArgb(230,230,230));
            }
            next=CreateTransparentIcon(b);
        }
        Icon previous=n.Icon;
        try { n.Icon=next; } catch { next.Dispose(); throw; }
        if(previous!=null) previous.Dispose();
        n.Text=name+": "+(value=="--"?"Unavailable":value+"%")+" | Right-click to exit";
        n.Visible=true;
        oldValue=value;
    }
    void UpdateMetrics() {
        ulong i,k,u;
        string c="--";
        if(GetSystemTimes(out i,out k,out u)) {
            if(sampled && i>=lastIdle && k>=lastKernel && u>=lastUser) {
                ulong total=(k-lastKernel)+(u-lastUser);
                if(total>0) c=Math.Max(0,Math.Min(100,(int)Math.Round(100.0*(1.0-(double)(i-lastIdle)/total)))).ToString();
            }
            lastIdle=i; lastKernel=k; lastUser=u; sampled=true;
        } else sampled=false;
        MEM m=new MEM(); m.Size=(uint)Marshal.SizeOf(typeof(MEM));
        SetIcon(cpu,c,"CPU",Color.FromArgb(255, 115, 115),ref cpuValue);
        SetIcon(ram,GlobalMemoryStatusEx(ref m)?m.Load.ToString():"--","RAM",Color.FromArgb(100, 195, 255),ref ramValue);
    }
    static void Release(NotifyIcon n) {
        n.Visible=false; Icon old=n.Icon; n.Dispose(); if(old!=null) old.Dispose();
    }
    protected override void Dispose(bool disposing) {
        if(disposing) { timer.Stop(); timer.Dispose(); Release(cpu); Release(ram); menu.Dispose(); }
        base.Dispose(disposing);
    }
    public static void Run(string readyFile) {
        bool created;
        using(System.Threading.Mutex mutex=new System.Threading.Mutex(true,@"Local\GoltashResourceTrayV2",out created)) {
            if(!created) return;
            try { using(GoltashResourceTrayV5 app=new GoltashResourceTrayV5()) { if(!String.IsNullOrEmpty(readyFile)) System.IO.File.WriteAllText(readyFile, System.Diagnostics.Process.GetCurrentProcess().Id.ToString()); Application.Run(app); } }
            finally { mutex.ReleaseMutex(); }
        }
    }
}
'@
}
[GoltashResourceTrayV5]::Run($ReadyFile)
