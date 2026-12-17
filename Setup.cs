using System;
using System.IO;
using System.Reflection;
using System.Windows.Forms;
using System.Diagnostics;

class Setup {
    [STAThread] static int Main(string[] args){
        bool test=args.Length==1 && args[0]=="--test";
        string dir=test?Path.Combine(Path.GetTempPath(),Guid.NewGuid().ToString()):
            Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"Programs","Pengu");
        string path=Path.Combine(dir,"Pengu.exe");
        try{
            if(!test && MessageBox.Show("Install Pengu to "+dir+" and add a Start menu shortcut?"+(File.Exists(path)?"\nThis will replace the installed copy. Close Pengu first.":""),
                "Pengu Setup",MessageBoxButtons.OKCancel)!=DialogResult.OK)return 0;
            Directory.CreateDirectory(dir);
            string temp=Path.Combine(dir,Guid.NewGuid()+".tmp");
            using(var input=Assembly.GetExecutingAssembly().GetManifestResourceStream("Pengu.exe"))
            using(var output=File.Open(temp,FileMode.CreateNew,FileAccess.Write))input.CopyTo(output);
            if(File.Exists(path))File.Replace(temp,path,null);else File.Move(temp,path);
            if(test){
                using(var p=Process.Start(path,"--test")){if(!p.WaitForExit(15000))return 2;return p.ExitCode;}
            }
            dynamic shell=Activator.CreateInstance(Type.GetTypeFromProgID("WScript.Shell"));
            dynamic link=shell.CreateShortcut(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Programs),"Pengu.lnk"));
            link.TargetPath=path;link.WorkingDirectory=dir;link.Save();
            Process.Start(path);return 0;
        }catch(Exception ex){if(!test)MessageBox.Show(ex.Message,"Pengu Setup");return 1;}
        finally{if(test && Directory.Exists(dir))Directory.Delete(dir,true);}
    }
}
