using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Net;
using System.Reflection;
using System.Security.Cryptography;
using System.Threading.Tasks;
using System.Windows.Forms;

class Setup {
    static Stream Resource(string name) {
        return Assembly.GetExecutingAssembly().GetManifestResourceStream(name);
    }

    static bool Valid(string path) {
        return Path.GetFileName(path).Equals("_forever_", StringComparison.OrdinalIgnoreCase)
            && File.Exists(Path.Combine(path, "Wow.exe"));
    }

    static string FindGame() {
        var paths = new List<string>();
        foreach (var drive in DriveInfo.GetDrives().Where(d => d.DriveType == DriveType.Fixed && d.IsReady))
            foreach (var parent in new[]{"Program Files (x86)", "Program Files", "Games", ""}) {
                var path = Path.Combine(drive.Name, parent, "World of Warcraft", "_forever_");
                if (Valid(path)) paths.Add(path);
            }
        if (paths.Count == 1) return paths[0];
        using (var pick = new OpenFileDialog { Title="Select Wow.exe inside World of Warcraft / _forever_", Filter="WoW Forever|Wow.exe" }) {
            if (pick.ShowDialog()!=DialogResult.OK) return null;
            string path = Path.GetDirectoryName(pick.FileName);
            if (!Valid(path)) throw new Exception("Choose the _forever_ version of WoW.");
            return path;
        }
    }

    static void ClosedGame() {
        if (Process.GetProcessesByName("Wow").Length > 0)
            throw new Exception("Close World of Warcraft and run setup again.");
    }

    internal static void Upgrade(string game) {
        var folder = Path.Combine(game, "Interface", "AddOns", "TrailDuo");
        var toc = Path.Combine(folder, "TrailDuo.toc");
        if (!File.Exists(toc) || !File.Exists(Path.Combine(folder, "TrailDuo.lua")) ||
            !File.Exists(Path.Combine(folder, "Preset.lua")))
            throw new Exception("Install the full TrailDuo pack first.");
        var lines = File.ReadAllLines(toc);
        if (!lines.Contains("TrailDuo.lua") || !lines.Contains("Preset.lua") ||
            !lines.Any(l=>l=="## Version: 1.0.0" || l=="## Version: 1.1.0"))
            throw new Exception("This update needs TrailDuo 1.0 or 1.1.");
        var backup = Path.Combine(game, "TrailGuideBackup-"+Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(backup);
        var guide = Path.Combine(folder,"Guide.lua");
        var hadGuide = File.Exists(guide);
        File.Copy(toc,Path.Combine(backup,"TrailDuo.toc"));
        if (hadGuide) File.Copy(guide,Path.Combine(backup,"Guide.lua"));
        try {
            using (var source=Resource("Guide.lua"))
            using (var output=File.Create(guide)) source.CopyTo(output);
            File.WriteAllLines(toc,lines.Where(l=>l!="Guide.lua")
                .Select(l=>l=="## Version: 1.0.0" ? "## Version: 1.1.0" : l)
                .Concat(new[]{"Guide.lua"}));
        } catch {
            File.Copy(Path.Combine(backup,"TrailDuo.toc"),toc,true);
            if (hadGuide) File.Copy(Path.Combine(backup,"Guide.lua"),guide,true);
            else if (File.Exists(guide)) File.Delete(guide);
            throw;
        }
    }

    [STAThread]
    static void Main() {
        Application.EnableVisualStyles();
        try {
            ClosedGame();
            var game = FindGame();
            if (game == null) return;
#if GUIDE
            if (MessageBox.Show("Add the character guide and town reminders to TrailDuo?\n\n"+game+
                "\n\nAt level 10 the guide fills empty Wowdee plans. You spend points and train professions yourself.",
                "TrailDuo | Guide update", MessageBoxButtons.YesNo, MessageBoxIcon.Question)!=DialogResult.Yes) return;
            ClosedGame();
            Upgrade(game);
            MessageBox.Show("Ready. Log in to see the guide. Use /trail setup to reopen it.", "TrailDuo");
#else
            if (MessageBox.Show("Install 23 addon folders for Alliance, including Spoken audio and TrailDuo?\n\n"+game+
                "\n\nAbout 2.1 GB to download. Matching folders will be backed up. Other addons and saved settings stay in place. Please keep WoW and addon managers closed.",
                "TrailDuo | WoW Forever", MessageBoxButtons.YesNo, MessageBoxIcon.Question)!=DialogResult.Yes) return;
            var window = new Form { Text="TrailDuo | Installing addons", Width=520, Height=145, StartPosition=FormStartPosition.CenterScreen,
                FormBorderStyle=FormBorderStyle.FixedDialog, ControlBox=false };
            var label = new Label { Left=20, Top=16, Width=460, Height=40, Text="Preparing files..." };
            var bar = new ProgressBar { Left=20, Top=62, Width=460, Style=ProgressBarStyle.Marquee };
            window.Controls.AddRange(new Control[]{label,bar});
            window.Shown += async delegate {
                try {
                    var backup = await Task.Run(() => Install(game, s => window.Invoke(new Action(() => label.Text=s))));
                    MessageBox.Show(window, "All 23 addon folders installed. Start WoW Forever for your character guide."+
                        (backup==null ? "" : "\n\nPrevious folders saved in\n"+backup), "TrailDuo | Ready");
                } catch(Exception e) { Error(e); }
                window.Close();
            };
            Application.Run(window);
#endif
        } catch(Exception e) { Error(e); }
    }

    static void Error(Exception e) {
        MessageBox.Show(e.Message, "TrailDuo | Installation stopped", MessageBoxButtons.OK, MessageBoxIcon.Error);
    }

    static void Download(string url, string zip, Action<string> report) {
        ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12;
        for (int attempt=1; ; attempt++) {
            try {
                using (var web = new WebClient()) {
                    long last = -1;
                    web.DownloadProgressChanged += (sender,e) => {
                        var mb = e.BytesReceived / 1000000;
                        if (last != mb) { last=mb; report("   " + mb + " MB downloaded"); }
                    };
                    web.DownloadFileTaskAsync(new Uri(url),zip).GetAwaiter().GetResult();
                    return;
                }
            } catch(WebException) {
                if (attempt>=3) throw;
                System.Threading.Thread.Sleep(1500*attempt);
            }
        }
    }

    internal static string Install(string game, Action<string> status) {
        var target = Path.Combine(game, "Interface", "AddOns");
        Directory.CreateDirectory(target);
        var id = DateTime.Now.ToString("yyyyMMdd-HHmmss")+"-"+Guid.NewGuid().ToString("N").Substring(0,6);
        var stage = Path.Combine(game, "TrailTemp-"+id);
        var backup = Path.Combine(game, "TrailBackup-"+id);
        Directory.CreateDirectory(stage);
        try {
            var names = new List<string>{"TrailDuo"};
            using (var list = new StreamReader(Resource("packages.txt"))) {
                string line;
                int n=0;
                while ((line=list.ReadLine())!=null) {
                    string[] parts=line.Split(' ');
                    var zip=Path.Combine(stage,"package.zip");
                    var title=(++n)+" of 17   "+Path.GetFileName(parts[1]);
                    status(title);
                    try {
                        Download(parts[1],zip,s=>status(title+"\n"+s));
                        status(title+"\nVerifying and unpacking...");
                        using (var file=File.OpenRead(zip))
                        using (var sha=SHA256.Create())
                            if (BitConverter.ToString(sha.ComputeHash(file)).Replace("-","").ToLowerInvariant()!=parts[0])
                                throw new Exception("Checksum mismatch. Please retry later.");
                        ZipFile.ExtractToDirectory(zip,stage);
                        File.Delete(zip);
                        names.AddRange(parts[2].Split(','));
                    } catch(Exception e) { throw new Exception(title+"\n"+e.Message); }
                }
            }
            Directory.CreateDirectory(Path.Combine(stage,"TrailDuo"));
            foreach (var name in new[]{"TrailDuo.toc","TrailDuo.lua","Preset.lua","Bindings.xml","Guide.lua"})
                using (var input=Resource(name))
                using (var output=File.Create(Path.Combine(stage,"TrailDuo",name))) input.CopyTo(output);
            if (names.Distinct().Count()!=23 || names.Any(name=>Directory.GetFiles(Path.Combine(stage,name),"*.toc").Length==0))
                throw new Exception("Missing addon files.");
            ClosedGame();
            status("Saving previous folders and installing addons...");
            var undo = new Stack<Action>();
            try {
                foreach (var name in names) {
                    string dest=Path.Combine(target,name), old=Path.Combine(backup,name), src=Path.Combine(stage,name);
                    if (Directory.Exists(dest)) {
                        Directory.CreateDirectory(backup);
                        Directory.Move(dest,old);
                        undo.Push(()=>Directory.Move(old,dest));
                    }
                    Directory.Move(src,dest);
                    undo.Push(()=>Directory.Move(dest,src));
                }
            } catch {
                bool failed=false;
                foreach (var action in undo) try { action(); } catch { failed=true; }
                if (failed) throw new Exception("Restore incomplete. Previous addons are in "+backup);
                throw;
            }
            return Directory.Exists(backup) ? backup : null;
        } finally {
            try { Directory.Delete(stage,true); } catch(IOException) {} catch(UnauthorizedAccessException) {}
        }
    }
}
