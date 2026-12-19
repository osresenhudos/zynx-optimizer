using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.Json;
using Microsoft.Win32;

namespace Zynx.App;

public sealed class MainForm : Form
{
    // Monochrome palette (OpenCode-like)
    private static readonly Color Bg = Color.FromArgb(15, 15, 15);
    private static readonly Color SideBg = Color.FromArgb(20, 20, 20);
    private static readonly Color CardBg = Color.FromArgb(26, 26, 26);
    private static readonly Color CardHover = Color.FromArgb(36, 36, 36);
    private static readonly Color Border = Color.FromArgb(46, 46, 46);
    private static readonly Color TextFg = Color.FromArgb(237, 237, 237);
    private static readonly Color Muted = Color.FromArgb(154, 154, 154);
    private static readonly Color ActiveBg = Color.FromArgb(42, 42, 42);

    private static readonly Font IconFont = new("Segoe MDL2 Assets", 15f);
    private static readonly Font IconSmall = new("Segoe MDL2 Assets", 10.5f);

    private readonly List<ZynxAction> actions;
    private readonly string stateDir;
    private readonly string logPath;
    private readonly TextBox logBox;
    private readonly Label statusLabel;
    private readonly TableLayoutPanel contentHost;
    private readonly Label titleLabel;
    private readonly Label subtitleLabel;
    private readonly Label chipLabel;
    private readonly Dictionary<string, Panel> navItems = new();
    private string currentView = "Dashboard";

    private const string LogoGlyph = "\uE713";
    private static readonly (string Name, string Glyph)[] Nav =
    {
        ("Dashboard", "\uE80F"),
        ("Limpeza", "\uE74D"),
        ("Tweaks", "\uE713"),
        ("Privacidade", "\uE72E"),
        ("Desempenho", "\uE945"),
        ("Serviços", "\uE90F"),
        ("Log", "\uE7C3"),
    };

    private static readonly string[] QuickIds = { "diag.system", "clean.dns", "tweak.gamemode", "tweak.powerplan" };

    public MainForm()
    {
        Text = "Zynx Optimizer";
        BackColor = Bg;
        ForeColor = TextFg;
        MinimumSize = new Size(1100, 700);
        Size = new Size(1180, 780);
        StartPosition = FormStartPosition.CenterScreen;
        Font = new Font("Segoe UI", 10f);
        AutoScaleMode = AutoScaleMode.Dpi;

        stateDir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.CommonApplicationData), "Zynx");
        Directory.CreateDirectory(Path.Combine(stateDir, "logs"));
        Directory.CreateDirectory(Path.Combine(stateDir, "backups"));
        logPath = Path.Combine(stateDir, "logs", "wot.log");
        actions = BuildActions();

        var root = new TableLayoutPanel { Dock = DockStyle.Fill, ColumnCount = 2, RowCount = 2, BackColor = Bg, Margin = Padding.Empty };
        root.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 72));
        root.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
        root.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
        root.RowStyles.Add(new RowStyle(SizeType.Absolute, 30));
        Controls.Add(root);

        // Sidebar
        var side = new Panel { Dock = DockStyle.Fill, BackColor = SideBg };
        root.Controls.Add(side, 0, 0);
        var logo = new Label
        {
            Text = LogoGlyph, Font = new Font("Segoe MDL2 Assets", 18f), ForeColor = TextFg,
            BackColor = Color.FromArgb(30, 30, 30), Size = new Size(44, 44), Location = new Point(14, 16),
            TextAlign = ContentAlignment.MiddleCenter
        };
        side.Controls.Add(logo);

        var y = 84;
        foreach (var (name, glyph) in Nav)
        {
            var item = BuildNavItem(name, glyph, y);
            navItems[name] = item;
            side.Controls.Add(item);
            y += 52;
        }

        var version = new Label
        {
            Text = "0.3.0", ForeColor = Muted, Font = new Font("Segoe UI", 8.5f), AutoSize = false,
            Size = new Size(44, 24), TextAlign = ContentAlignment.MiddleCenter, Anchor = AnchorStyles.Bottom,
            Location = new Point(14, side.Height - 44)
        };
        side.Resize += (_, _) => version.Top = side.Height - 44;
        side.Controls.Add(version);

        // Main column
        var main = new TableLayoutPanel { Dock = DockStyle.Fill, ColumnCount = 1, RowCount = 2, BackColor = Bg, Margin = Padding.Empty };
        main.RowStyles.Add(new RowStyle(SizeType.Absolute, 104));
        main.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
        root.Controls.Add(main, 1, 0);

        var header = new Panel { Dock = DockStyle.Fill, BackColor = Bg, Padding = new Padding(30, 22, 30, 0) };
        main.Controls.Add(header, 0, 0);
        titleLabel = new Label { Text = "Dashboard", Font = new Font("Segoe UI", 24f, FontStyle.Bold), ForeColor = TextFg, AutoSize = true, Location = new Point(30, 16) };
        subtitleLabel = new Label { Text = "", Font = new Font("Segoe UI", 9.5f), ForeColor = Muted, AutoSize = true, Location = new Point(32, 60) };
        chipLabel = new Label
        {
            Text = "AGPLv3  ·  LOCAL", ForeColor = Muted, BackColor = Color.FromArgb(24, 24, 24),
            Font = new Font("Segoe UI", 8.5f), Size = new Size(150, 30), TextAlign = ContentAlignment.MiddleCenter,
            Anchor = AnchorStyles.Top | AnchorStyles.Right
        };
        header.Controls.AddRange(new Control[] { titleLabel, subtitleLabel, chipLabel });
        header.Resize += (_, _) => chipLabel.Left = header.Width - chipLabel.Width - 30;

        contentHost = new TableLayoutPanel { Dock = DockStyle.Fill, BackColor = Bg, Padding = new Padding(30, 0, 30, 16), ColumnCount = 1, AutoScroll = true };
        main.Controls.Add(contentHost, 0, 1);

        logBox = new TextBox
        {
            Multiline = true, ReadOnly = true, ScrollBars = ScrollBars.Vertical, Dock = DockStyle.Fill,
            BackColor = Color.FromArgb(18, 18, 18), ForeColor = Color.FromArgb(210, 210, 210),
            Font = new Font("Consolas", 9.5f), BorderStyle = BorderStyle.FixedSingle
        };

        statusLabel = new Label
        {
            Dock = DockStyle.Fill, Text = "  Pronto.", ForeColor = Muted, BackColor = Color.FromArgb(18, 18, 18),
            TextAlign = ContentAlignment.MiddleLeft, Font = new Font("Segoe UI", 9f)
        };
        root.Controls.Add(statusLabel, 0, 1);
        root.SetColumnSpan(statusLabel, 2);

        Load += (_, _) =>
        {
            var args = Environment.GetCommandLineArgs();
            var idx = Array.IndexOf(args, "--view");
            var view = idx >= 0 && idx + 1 < args.Length ? ResolveView(args[idx + 1]) : "Dashboard";
            ApplyView(view);
            Log("Zynx iniciado. Estado: " + stateDir);
        };
    }

    private static string ResolveView(string v) => v.ToLowerInvariant() switch
    {
        "services" or "servicos" => "Serviços",
        "privacy" => "Privacidade",
        "perf" or "performance" => "Desempenho",
        "clean" or "limpeza" => "Limpeza",
        "tweaks" => "Tweaks",
        "log" => "Log",
        _ => "Dashboard"
    };

    private Panel BuildNavItem(string name, string glyph, int top)
    {
        var item = new Panel { Size = new Size(44, 44), Location = new Point(14, top), BackColor = SideBg, Cursor = Cursors.Hand };
        var icon = new Label
        {
            Text = glyph, Font = IconFont, ForeColor = Muted, Dock = DockStyle.Fill,
            TextAlign = ContentAlignment.MiddleCenter, BackColor = SideBg, Cursor = Cursors.Hand
        };
        item.Controls.Add(icon);
        void Click(object? s, EventArgs e) => ApplyView(name);
        item.Click += Click; icon.Click += Click;
        icon.MouseEnter += (_, _) => { item.BackColor = CardHover; icon.BackColor = CardHover; };
        icon.MouseLeave += (_, _) => { item.BackColor = name == currentView ? ActiveBg : SideBg; icon.BackColor = name == currentView ? ActiveBg : SideBg; };
        return item;
    }

    private void ApplyView(string view)
    {
        currentView = view;
        foreach (var kv in navItems)
        {
            bool active = kv.Key == view;
            kv.Value.BackColor = active ? ActiveBg : SideBg;
            foreach (Control c in kv.Value.Controls) c.BackColor = active ? ActiveBg : SideBg;
            foreach (Control c in kv.Value.Controls) c.ForeColor = active ? TextFg : Muted;
        }

        titleLabel.Text = view;
        subtitleLabel.Text = view switch
        {
            "Dashboard" => "Tudo o que importa sobre o seu PC: o que está acontecendo e o que dá para ajustar.",
            "Limpeza" => "Ações seguras de limpeza. Nada roda sem confirmação.",
            "Tweaks" => "Ajustes reversíveis, com backup automático antes de alterar.",
            "Privacidade" => "Reduz coleta de telemetria e dados de uso. Tudo com backup e desfazer.",
            "Desempenho" => "Ajustes visuais e de resposta do sistema. Nada irreversível.",
            "Serviços" => "Desativa serviços opcionais. Requer administrador; efeito completo após reiniciar.",
            "Log" => "Registro local de tudo o que a WOT fez neste PC.",
            _ => ""
        };

        // Detach persistent log box before clearing
        if (logBox.Parent != null) logBox.Parent.Controls.Remove(logBox);

        contentHost.SuspendLayout();
        contentHost.Controls.Clear();
        contentHost.RowStyles.Clear();
        contentHost.ColumnStyles.Clear();
        contentHost.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));

        switch (view)
        {
            case "Dashboard":
                BuildDashboard();
                break;
            case "Limpeza":
                BuildTilesView(actions.Where(a => a.Id.StartsWith("clean.")));
                break;
            case "Tweaks":
                BuildTilesView(actions.Where(a => a.Id.StartsWith("tweak.")));
                break;
            case "Privacidade":
                BuildTilesView(actions.Where(a => a.Id.StartsWith("privacy.")));
                break;
            case "Desempenho":
                BuildTilesView(actions.Where(a => a.Id.StartsWith("perf.")));
                break;
            case "Serviços":
                BuildTilesView(actions.Where(a => a.Id.StartsWith("service.")));
                break;
            case "Log":
                contentHost.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
                logBox.Dock = DockStyle.Fill;
                contentHost.Controls.Add(logBox, 0, 0);
                break;
        }
        contentHost.ResumeLayout();
        statusLabel.Text = "  Seção: " + view;
    }

    private void BuildDashboard()
    {
        contentHost.RowStyles.Add(new RowStyle(SizeType.Absolute, 224));
        contentHost.RowStyles.Add(new RowStyle(SizeType.Absolute, 34));
        contentHost.RowStyles.Add(new RowStyle(SizeType.Absolute, 238));
        contentHost.RowStyles.Add(new RowStyle(SizeType.Percent, 100));

        var cardsRow = new TableLayoutPanel { Dock = DockStyle.Fill, ColumnCount = 2, RowCount = 1, Margin = new Padding(0) };
        cardsRow.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 56));
        cardsRow.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 44));
        contentHost.Controls.Add(cardsRow, 0, 0);

        // Left: diagnostic card
        var diag = MakeCard();
        diag.Margin = new Padding(0, 0, 10, 10);
        cardsRow.Controls.Add(diag, 0, 0);

        var kicker = new Label { Text = "DIAGNÓSTICO DO SISTEMA", ForeColor = Muted, Font = new Font("Segoe UI", 8f, FontStyle.Bold), AutoSize = true, Location = new Point(20, 18) };
        var big = new Label { Text = $"{actions.Count} ações seguras", ForeColor = TextFg, Font = new Font("Segoe UI", 20f, FontStyle.Bold), AutoSize = true, Location = new Point(20, 44) };
        var reversible = actions.Count(a => a.Reversible);
        var sub = new Label { Text = $"{reversible} reversíveis · 0 telemetria · sem cobrança", ForeColor = Muted, Font = new Font("Segoe UI", 9f), AutoSize = true, Location = new Point(22, 84) };
        var cpu = new Label { Text = "\uE950  " + GetCpuName(), ForeColor = Muted, Font = new Font("Segoe UI", 9f), AutoSize = true, Location = new Point(22, 118) };
        var mem = new Label { Text = "\uE950  " + GetRamSummary(), ForeColor = Muted, Font = new Font("Segoe UI", 9f), AutoSize = true, Location = new Point(22, 140) };
        var diagBtn = MakeButton("Rodar diagnóstico", primary: false);
        diagBtn.Location = new Point(20, 172);
        diagBtn.Click += async (_, _) => await RunDiagnosticAsync(diagBtn);
        diag.Controls.AddRange(new Control[] { kicker, big, sub, cpu, mem, diagBtn });

        // Right: principles card
        var prin = MakeCard();
        prin.Margin = new Padding(10, 0, 0, 10);
        cardsRow.Controls.Add(prin, 1, 0);
        var pk = new Label { Text = "PRINCÍPIOS", ForeColor = Muted, Font = new Font("Segoe UI", 8f, FontStyle.Bold), AutoSize = true, Location = new Point(20, 18) };
        prin.Controls.Add(pk);
        var lines = new (string Glyph, string Text)[]
        {
            ("\uE72E", "Gratuito e aberto (AGPLv3)"),
            ("\uE8A3", "Sem conta, sem telemetria"),
            ("\uE777", "Backup antes de alterar"),
            ("\uE73E", "Sem promessas de FPS"),
        };
        var ly = 48;
        foreach (var (glyph, text) in lines)
        {
            prin.Controls.Add(new Label { Text = glyph, ForeColor = Muted, Font = IconSmall, AutoSize = true, Location = new Point(20, ly + 2) });
            prin.Controls.Add(new Label { Text = text, ForeColor = TextFg, Font = new Font("Segoe UI", 9.5f), AutoSize = true, Location = new Point(46, ly) });
            ly += 32;
        }
        prin.Controls.Add(new Label { Text = "Cada ação mostra o que vai fazer.", ForeColor = Muted, Font = new Font("Segoe UI", 8.5f), AutoSize = true, Location = new Point(20, ly + 6) });

        // Quick actions label
        var section = new Label { Text = "AÇÕES RÁPIDAS", ForeColor = Muted, Font = new Font("Segoe UI", 8.5f, FontStyle.Bold), Dock = DockStyle.Fill, TextAlign = ContentAlignment.BottomLeft, Margin = new Padding(2, 0, 0, 6) };
        contentHost.Controls.Add(section, 0, 1);

        // Tiles (quick actions only)
        var grid = BuildTileGrid(actions.Where(a => QuickIds.Contains(a.Id)));
        contentHost.Controls.Add(grid, 0, 2);
    }

    private void BuildTilesView(IEnumerable<ZynxAction> list)
    {
        var count = list.Count();
        var rows = Math.Max(1, (count + 1) / 2);
        var height = rows * 128;
        contentHost.RowStyles.Add(new RowStyle(SizeType.Absolute, 34));
        contentHost.RowStyles.Add(new RowStyle(SizeType.Absolute, height));
        contentHost.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
        var section = new Label { Text = currentView.ToUpperInvariant(), ForeColor = Muted, Font = new Font("Segoe UI", 8.5f, FontStyle.Bold), Dock = DockStyle.Fill, TextAlign = ContentAlignment.BottomLeft, Margin = new Padding(2, 0, 0, 6) };
        contentHost.Controls.Add(section, 0, 0);
        contentHost.Controls.Add(BuildTileGrid(list), 0, 1);
    }

    private TableLayoutPanel BuildTileGrid(IEnumerable<ZynxAction> list)
    {
        var items = list.ToList();
        var rows = Math.Max(1, (items.Count + 1) / 2);
        var grid = new TableLayoutPanel { Dock = DockStyle.Fill, ColumnCount = 2, RowCount = rows, Margin = new Padding(0) };
        grid.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 50));
        grid.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 50));
        for (var i = 0; i < rows; i++) grid.RowStyles.Add(new RowStyle(SizeType.Percent, 100f / rows));
        for (var i = 0; i < items.Count; i++)
        {
            grid.Controls.Add(BuildTile(items[i]), i % 2, i / 2);
        }
        return grid;
    }

    private Panel BuildTile(ZynxAction a)
    {
        var tile = MakeCard();
        tile.Margin = new Padding(0, 0, 10, 10);
        tile.Cursor = Cursors.Hand;

        var icon = new Label
        {
            Text = GlyphFor(a.Id), Font = IconFont, ForeColor = TextFg, BackColor = CardBg,
            Size = new Size(34, 34), Location = new Point(16, 18), TextAlign = ContentAlignment.MiddleCenter, Cursor = Cursors.Hand
        };
        var title = new Label { Text = a.Name, ForeColor = TextFg, Font = new Font("Segoe UI", 10.5f, FontStyle.Bold), AutoSize = true, Location = new Point(16, 60), Cursor = Cursors.Hand, BackColor = CardBg };
        var desc = new Label { Text = a.Description, ForeColor = Muted, Font = new Font("Segoe UI", 8.75f), Size = new Size(330, 34), Location = new Point(16, 82), Cursor = Cursors.Hand, BackColor = CardBg };
        var hint = new Label { Text = "\uE76C", Font = IconSmall, ForeColor = Muted, AutoSize = true, Location = new Point(0, 0), Anchor = AnchorStyles.Top | AnchorStyles.Right, Cursor = Cursors.Hand, BackColor = CardBg };
        tile.Controls.AddRange(new Control[] { icon, title, desc, hint });
        tile.Resize += (_, _) =>
        {
            hint.Location = new Point(tile.Width - 30, 16);
            desc.Width = tile.Width - 32;
        };

        void Open(object? s, EventArgs e) => OpenAction(a);
        foreach (Control c in new Control[] { tile, icon, title, desc, hint }) c.Click += Open;

        void Enter(object? s, EventArgs e) { tile.BackColor = CardHover; foreach (Control c in tile.Controls) c.BackColor = CardHover; }
        void Leave(object? s, EventArgs e) { tile.BackColor = CardBg; foreach (Control c in tile.Controls) c.BackColor = CardBg; }
        tile.MouseEnter += Enter; tile.MouseLeave += Leave;
        foreach (Control c in new Control[] { icon, title, desc, hint }) { c.MouseEnter += Enter; c.MouseLeave += Leave; }

        return tile;
    }

    private static string GlyphFor(string id) => id switch
    {
        "diag.system" => "\uE90F",
        "clean.dns" => "\uE774",
        "tweak.gamemode" => "\uE7FC",
        "tweak.powerplan" => "\uE945",
        _ => "\uE713"
    };

    private void OpenAction(ZynxAction a)
    {
        using var dlg = new ActionDialog(a, stateDir, Log);
        dlg.ShowDialog(this);
    }

    private async Task RunDiagnosticAsync(Button btn)
    {
        btn.Enabled = false;
        btn.Text = "Rodando...";
        try
        {
            var action = actions.First(x => x.Id == "diag.system");
            var result = await Task.Run(() => action.Apply(stateDir));
            Log("[diag.system] " + result.Replace('\n', ' ').Replace('\r', ' ').Trim());
            using var dlg = new ActionDialog(action, stateDir, Log, result);
            dlg.ShowDialog(this);
        }
        catch (Exception ex)
        {
            Log("[diag.system] ERRO: " + ex.Message);
        }
        finally
        {
            btn.Enabled = true;
            btn.Text = "Rodar diagnóstico";
        }
    }

    private Panel MakeCard()
    {
        var card = new Panel { Dock = DockStyle.Fill, BackColor = CardBg, Margin = new Padding(0) };
        card.Paint += (_, e) => ControlPaint.DrawBorder(e.Graphics, card.ClientRectangle, Border, ButtonBorderStyle.Solid);
        return card;
    }

    private Button MakeButton(string text, bool primary)
    {
        var b = new Button
        {
            Text = text,
            FlatStyle = FlatStyle.Flat,
            Size = new Size(150, 34),
            Cursor = Cursors.Hand,
            Font = new Font("Segoe UI", 9f),
            BackColor = primary ? TextFg : Color.FromArgb(34, 34, 34),
            ForeColor = primary ? Color.FromArgb(15, 15, 15) : TextFg
        };
        b.FlatAppearance.BorderColor = primary ? TextFg : Border;
        b.FlatAppearance.BorderSize = 1;
        return b;
    }

    private void Log(string msg)
    {
        var line = $"[{DateTime.Now:HH:mm:ss}] {msg}";
        logBox.AppendText(line + Environment.NewLine);
        try { File.AppendAllText(logPath, $"[{DateTime.Now:o}] {msg}{Environment.NewLine}"); } catch { }
        statusLabel.Text = "  " + msg.Split('\n')[0];
    }

    private static string GetCpuName()
    {
        try
        {
            var v = Registry.GetValue(@"HKEY_LOCAL_MACHINE\HARDWARE\DESCRIPTION\System\CentralProcessor\0", "ProcessorNameString", null) as string;
            if (!string.IsNullOrWhiteSpace(v)) return v.Trim();
        }
        catch { }
        return Environment.GetEnvironmentVariable("PROCESSOR_IDENTIFIER") ?? "CPU";
    }

    private static string GetRamSummary()
    {
        try
        {
            var st = new MEMORYSTATUSEX();
            st.dwLength = (uint)Marshal.SizeOf<MEMORYSTATUSEX>();
            if (GlobalMemoryStatusEx(ref st))
            {
                var total = st.ullTotalPhys / 1024d / 1024d / 1024d;
                var avail = st.ullAvailPhys / 1024d / 1024d / 1024d;
                return $"RAM  {avail:0.0} GB livres de {total:0.0} GB";
            }
        }
        catch { }
        return "RAM";
    }

    private static List<ZynxAction> BuildActions()
    {
        static RegSpec Hkcu(string key, string name, object value, RegistryValueKind kind = RegistryValueKind.DWord) =>
            new(RegistryHive.CurrentUser, key, name, value, kind);
        static RegSpec Hklm(string key, string name, object value) =>
            new(RegistryHive.LocalMachine, key, name, value, RegistryValueKind.DWord);

        var list = new List<ZynxAction>
        {
            new DiagAction(),
            new DnsFlushAction(),
            new GameModeAction(),
            new PowerPlanAction(),

            // Privacidade / telemetria
            new RegistryTweak("privacy.diagtrack", "Desativar DiagTrack",
                "Desliga o serviço de telemetria DiagTrack (Start=4). Requer administrador; efeito completo após reiniciar.", "medium",
                Hklm(@"SYSTEM\CurrentControlSet\Services\DiagTrack", "Start", 4)),
            new RegistryTweak("privacy.activity", "Histórico de atividades",
                "Desativa o histórico de atividades e o envio de atividades para a nuvem.", "low",
                Hkcu(@"Software\Microsoft\Windows\CurrentVersion\Privacy", "EnableActivityFeed", 0),
                Hkcu(@"Software\Microsoft\Windows\CurrentVersion\Privacy", "PublishUserActivities", 0),
                Hkcu(@"Software\Microsoft\Windows\CurrentVersion\Privacy", "UploadUserActivities", 0)),
            new RegistryTweak("privacy.inking", "Coleta de digitação e escrita",
                "Restringe a coleta de texto digitado e de escrita à mão para personalização.", "low",
                Hkcu(@"Software\Microsoft\InputPersonalization", "RestrictImplicitInkCollection", 1),
                Hkcu(@"Software\Microsoft\InputPersonalization", "RestrictImplicitTextCollection", 1)),
            new RegistryTweak("privacy.speech", "Reconhecimento de voz online",
                "Desativa o reconhecimento de voz online do Windows.", "low",
                Hkcu(@"Software\Microsoft\Speech_OneCore\Settings\OnlineSpeechPrivacy", "HasAccepted", 0)),
            new RegistryTweak("privacy.searchweb", "Busca web no Iniciar",
                "Remove resultados da web (Bing) na busca do menu Iniciar.", "low",
                Hkcu(@"Software\Microsoft\Windows\CurrentVersion\Search", "BingSearchEnabled", 0),
                Hkcu(@"Software\Microsoft\Windows\CurrentVersion\Search", "CortanaConsent", 0)),
            new RegistryTweak("privacy.location", "Localização",
                "Nega acesso à localização para os aplicativos do usuário.", "low",
                Hkcu(@"Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location", "Value", "Deny", RegistryValueKind.String)),
            new RegistryTweak("privacy.feedback", "Pedidos de feedback",
                "Desativa os pedidos de feedback do Windows.", "low",
                Hkcu(@"Software\Microsoft\Siuf\Rules", "NumberOfSIUFInPeriod", 0),
                Hkcu(@"Software\Microsoft\Siuf\Rules", "PeriodInMinutes", 0)),
            new RegistryTweak("privacy.defender.samples", "Defender: pedir confirmação de amostras",
                "Define envio de amostras ao Defender como 'perguntar antes de enviar'. Requer administrador.", "medium",
                Hklm(@"SOFTWARE\Microsoft\Windows Defender\Spynet", "SubmitSamplesConsent", 1)),

            // Desempenho
            new RegistryTweak("perf.startupdelay", "Reduzir atraso de inicialização",
                "Remove o atraso artificial (10 s) dos apps de inicialização do Explorer.", "low",
                Hkcu(@"Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize", "StartupDelayInMSec", 0)),
            new RegistryTweak("perf.menudelay", "Reduzir atraso dos menus",
                "Reduz o tempo de abertura de menus (400 ms -> 20 ms).", "low",
                Hkcu(@"Control Panel\Desktop", "MenuShowDelay", "20", RegistryValueKind.String)),
            new RegistryTweak("perf.transparency", "Reduzir transparência",
                "Desativa os efeitos de transparência do Windows.", "low",
                Hkcu(@"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", "EnableTransparency", 0)),
            new RegistryTweak("perf.windrag", "Mover janelas pelo contorno",
                "Ao arrastar janelas, mostra só o contorno em vez do conteúdo completo.", "low",
                Hkcu(@"Control Panel\Desktop", "DragFullWindows", "0", RegistryValueKind.String)),
            new RegistryTweak("perf.classicmenu", "Menu de contexto clássico (Win11)",
                "Restaura o menu de botão direito completo do Windows 10 no Windows 11.", "low",
                Hkcu(@"Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32", "", "", RegistryValueKind.String)),

            // Serviços
            new RegistryTweak("service.sysmain", "Desativar SysMain (Superfetch)",
                "Define o serviço SysMain como desativado. Em HD pode piorar o carregamento de apps; em SSD o ganho costuma ser pequeno. Requer reiniciar.", "medium",
                new RegSpec(RegistryHive.LocalMachine, @"SYSTEM\CurrentControlSet\Services\SysMain", "Start", 4, RegistryValueKind.DWord, true)),
            new RegistryTweak("service.remoteregistry", "Desativar Registro Remoto",
                "Desativa o serviço RemoteRegistry (acesso remoto ao registro). Pouco impacto no uso doméstico e reduz superfície de ataque.", "low",
                new RegSpec(RegistryHive.LocalMachine, @"SYSTEM\CurrentControlSet\Services\RemoteRegistry", "Start", 4, RegistryValueKind.DWord, true)),
            new RegistryTweak("service.wsearch", "Desativar Windows Search",
                "Desativa a indexação e a busca do Windows. A busca do menu Iniciar e do Explorer fica limitada. Requer reiniciar.", "medium",
                new RegSpec(RegistryHive.LocalMachine, @"SYSTEM\CurrentControlSet\Services\WSearch", "Start", 4, RegistryValueKind.DWord, true)),
            new RegistryTweak("service.wappush", "Desativar WAP Push Routing",
                "Desativa o serviço de roteamento de mensagens WAP push (dmwappushservice). Raramente necessário em desktop.", "low",
                new RegSpec(RegistryHive.LocalMachine, @"SYSTEM\CurrentControlSet\Services\dmwappushservice", "Start", 4, RegistryValueKind.DWord, true)),
        };
        list.AddRange(ZynxPack.Build());
        return list;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct MEMORYSTATUSEX
    {
        public uint dwLength;
        public uint dwMemoryLoad;
        public ulong ullTotalPhys;
        public ulong ullAvailPhys;
        public ulong ullTotalPageFile;
        public ulong ullAvailPageFile;
        public ulong ullTotalVirtual;
        public ulong ullAvailVirtual;
        public ulong ullAvailExtendedVirtual;
    }

    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern bool GlobalMemoryStatusEx(ref MEMORYSTATUSEX lpBuffer);
}
