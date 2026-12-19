using System;
using System.IO;
using System.Windows.Forms;
using System.Runtime.InteropServices;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;

class Parkour : Form {
    [DllImport("user32.dll")] static extern bool IsWindow(IntPtr window);
    [DllImport("user32.dll")] static extern bool GetClientRect(IntPtr window, out Rect rect);
    [DllImport("user32.dll")] static extern IntPtr SetParent(IntPtr child, IntPtr parent);
    [DllImport("user32.dll")] static extern bool SetProcessDPIAware();
    struct Rect { public int Left, Top, Right, Bottom; }
    readonly WebView2 game = new WebView2();
    readonly Timer resize = new Timer { Interval = 100 };
    readonly IntPtr parent;
    readonly string result;
    string Origin;
    bool ready, shown;
    System.Diagnostics.Process server;

    Parkour(string[] args) {
        parent = new IntPtr(long.Parse(args[0]));
        result = args[1];
        FormBorderStyle = FormBorderStyle.None;
        ShowInTaskbar = false;
        BackColor = System.Drawing.Color.FromArgb(13, 14, 30);
        game.Dock = DockStyle.Fill;
        Controls.Add(game);
        resize.Tick += delegate { Fit(); };
    }

    void Fit() {
        Rect area;
        if (!IsWindow(parent)) { Close(); return; }
        if (GetClientRect(parent, out area) && area.Right > 0 && area.Bottom > 0)
        {
            bool reveal = ready && !shown && File.Exists(result + ".go");
            if (reveal) shown = true;
            SetBounds(shown ? 0 : -area.Right - 10, 0, area.Right, area.Bottom);
            if (reveal) {
                game.CoreWebView2.PostWebMessageAsString("start");
                game.Focus();
            }
        }
    }

    async void StartGame() {
        try {
            var path = Path.GetDirectoryName(result);
            var env = await CoreWebView2Environment.CreateAsync(null, Path.Combine(path,"profile"));
            await game.EnsureCoreWebView2Async(env);
            var core = game.CoreWebView2;
            core.Settings.AreDefaultContextMenusEnabled = false;
            core.Settings.IsStatusBarEnabled = false;
            var start = new System.Diagnostics.ProcessStartInfo("node.exe", "start.mjs") {
                WorkingDirectory = Application.StartupPath,
                RedirectStandardInput = true, RedirectStandardOutput = true,
                UseShellExecute = false, CreateNoWindow = true
            };
            server = System.Diagnostics.Process.Start(start);
            Origin = await server.StandardOutput.ReadLineAsync();
            if (String.IsNullOrEmpty(Origin)) throw new IOException("无法启动本地城市场景服务");
            core.NavigationStarting += (s,e) => { e.Cancel = !e.Uri.StartsWith(Origin + "/", StringComparison.Ordinal); };
            core.NewWindowRequested += (s,e) => { e.Handled = true; };
            core.WebMessageReceived += (s,e) => {
                if (!e.Source.StartsWith(Origin + "/", StringComparison.Ordinal)) return;
                string value = e.TryGetWebMessageAsString();
                if (value == "ready") {
                    ready = true;
                    File.WriteAllText(result + ".ready", "");
                } else if (value == "error" || (shown && (value == "menu" || value == "captured" || value == "finished"))) {
                    File.WriteAllText(result, value);
                    BeginInvoke(new Action(Close));
                }
            };
            core.Navigate(Origin + "/?godot=1");
        } catch (Exception error) {
            File.WriteAllText(result, error.Message);
            Close();
        }
    }

    [STAThread]
    static void Main(string[] args) {
        SetProcessDPIAware();
        Application.EnableVisualStyles();
        using (var host = new Parkour(args)) {
            host.TopLevel = false;
            SetParent(host.Handle, host.parent);
            host.Fit();
            host.Show();
            host.resize.Start();
            host.FormClosed += delegate {
                if (host.server != null) host.server.StandardInput.Close();
                Application.ExitThread();
            };
            host.StartGame();
            Application.Run();
        }
    }
}
