namespace Zynx.App;

public sealed class ActionDialog : Form
{
    private static readonly Color Bg = Color.FromArgb(15, 15, 15);
    private static readonly Color CardBg = Color.FromArgb(26, 26, 26);
    private static readonly Color Border = Color.FromArgb(46, 46, 46);
    private static readonly Color TextFg = Color.FromArgb(237, 237, 237);
    private static readonly Color Muted = Color.FromArgb(154, 154, 154);

    private readonly ZynxAction action;
    private readonly string stateDir;
    private readonly Action<string> log;
    private readonly TextBox preview;
    private readonly Button undoBtn;

    public ActionDialog(ZynxAction action, string stateDir, Action<string> log, string? initialText = null)
    {
        this.action = action;
        this.stateDir = stateDir;
        this.log = log;

        Text = action.Name;
        BackColor = Bg;
        ForeColor = TextFg;
        Font = new Font("Segoe UI", 10f);
        StartPosition = FormStartPosition.CenterParent;
        FormBorderStyle = FormBorderStyle.FixedDialog;
        MaximizeBox = false;
        MinimizeBox = false;
        ClientSize = new Size(560, 460);

        var title = new Label { Text = action.Name, ForeColor = TextFg, Font = new Font("Segoe UI", 14f, FontStyle.Bold), AutoSize = true, Location = new Point(20, 18) };
        var desc = new Label
        {
            Text = action.Description + $"   ·   risco: {action.Risk}   ·   {(action.Reversible ? "reversível" : "sem desfazer")}",
            ForeColor = Muted, Font = new Font("Segoe UI", 9f), Location = new Point(22, 50), Size = new Size(516, 40)
        };
        var previewLabel = new Label { Text = "O QUE VAI ACONTECER", ForeColor = Muted, Font = new Font("Segoe UI", 8f, FontStyle.Bold), AutoSize = true, Location = new Point(22, 96) };

        preview = new TextBox
        {
            Multiline = true,
            ReadOnly = true,
            ScrollBars = ScrollBars.Vertical,
            BackColor = Color.FromArgb(18, 18, 18),
            ForeColor = Color.FromArgb(210, 210, 210),
            Font = new Font("Consolas", 9.5f),
            BorderStyle = BorderStyle.FixedSingle,
            Location = new Point(22, 120),
            Size = new Size(516, 240),
            Text = initialText ?? action.Preview()
        };

        var applyBtn = MakeButton("Aplicar", primary: true, new Point(246, 386));
        var previewBtn = MakeButton("Preview", primary: false, new Point(110, 386));
        undoBtn = MakeButton("Desfazer", primary: false, new Point(382, 386));
        var closeBtn = MakeButton("Fechar", primary: false, new Point(472, 386));
        closeBtn.Size = new Size(66, 34);
        undoBtn.Enabled = action.Reversible;

        previewBtn.Click += (_, _) => preview.Text = action.Preview();
        applyBtn.Click += (_, _) => Apply();
        undoBtn.Click += (_, _) => Undo();
        closeBtn.Click += (_, _) => Close();

        Controls.AddRange(new Control[] { title, desc, previewLabel, preview, previewBtn, applyBtn, undoBtn, closeBtn });
    }

    private static Button MakeButton(string text, bool primary, Point loc)
    {
        var b = new Button
        {
            Text = text,
            FlatStyle = FlatStyle.Flat,
            Size = new Size(110, 34),
            Location = loc,
            Cursor = Cursors.Hand,
            Font = new Font("Segoe UI", 9f),
            BackColor = primary ? TextFg : Color.FromArgb(34, 34, 34),
            ForeColor = primary ? Color.FromArgb(15, 15, 15) : TextFg
        };
        b.FlatAppearance.BorderColor = primary ? TextFg : Border;
        b.FlatAppearance.BorderSize = 1;
        return b;
    }

    private void Apply()
    {
        var confirm = MessageBox.Show(this,
            $"Aplicar \"{action.Name}\"?\n\n{action.Preview()}",
            "Confirmar ação", MessageBoxButtons.YesNo, MessageBoxIcon.Question);
        if (confirm != DialogResult.Yes) { log($"[{action.Id}] apply cancelado."); return; }
        try
        {
            var result = action.Apply(stateDir);
            preview.Text = result;
            log($"[{action.Id}] apply: {result.Replace('\n', ' ').Trim()}");
        }
        catch (Exception ex)
        {
            preview.Text = "ERRO: " + ex.Message;
            log($"[{action.Id}] ERRO apply: {ex.Message}");
        }
    }

    private void Undo()
    {
        try
        {
            var result = action.Undo(stateDir);
            preview.Text = result;
            log($"[{action.Id}] undo: {result.Replace('\n', ' ').Trim()}");
        }
        catch (Exception ex)
        {
            preview.Text = "ERRO: " + ex.Message;
            log($"[{action.Id}] ERRO undo: {ex.Message}");
        }
    }
}
