using System.Diagnostics;
using System.Text;
using System.Text.Json;
using Microsoft.Win32;

namespace Zynx.App;

public abstract class ZynxAction
{
    public abstract string Id { get; }
    public abstract string Name { get; }
    public abstract string Description { get; }
    public abstract string Risk { get; }
    public abstract bool Reversible { get; }
    public abstract string Preview();
    public abstract string Apply(string stateDir);
    public abstract string Undo(string stateDir);

    protected static string Run(string file, string args)
    {
        var psi = new ProcessStartInfo(file, args)
        {
            RedirectStandardOutput = true,
            RedirectStandardError = true,
            UseShellExecute = false,
            CreateNoWindow = true,
            StandardOutputEncoding = Encoding.UTF8,
            StandardErrorEncoding = Encoding.UTF8
        };
        using var p = Process.Start(psi) ?? throw new InvalidOperationException("Falha ao iniciar processo.");
        var stdout = p.StandardOutput.ReadToEnd();
        var stderr = p.StandardError.ReadToEnd();
        p.WaitForExit(15000);
        var text = (stdout + "\n" + stderr).Trim();
        if (p.ExitCode != 0) throw new InvalidOperationException($"{file} saiu com código {p.ExitCode}: {text}");
        return string.IsNullOrWhiteSpace(text) ? "(ok)" : text;
    }

    protected static void SaveBackup(string stateDir, string id, object data)
    {
        var path = Path.Combine(stateDir, "backups", id + ".json");
        File.WriteAllText(path, JsonSerializer.Serialize(new { id, savedAt = DateTime.Now, data }, new JsonSerializerOptions { WriteIndented = true }));
    }

    protected static JsonElement? LoadBackup(string stateDir, string id)
    {
        var path = Path.Combine(stateDir, "backups", id + ".json");
        if (!File.Exists(path)) return null;
        using var doc = JsonDocument.Parse(File.ReadAllText(path));
        return doc.RootElement.Clone();
    }
}

public sealed class DiagAction : ZynxAction
{
    public override string Id => "diag.system";
    public override string Name => "Diagnóstico do sistema";
    public override string Description => "Lê informações de CPU, RAM, GPU e disco. Somente leitura, nada é alterado.";
    public override string Risk => "low";
    public override bool Reversible => false;
    public override string Preview() => "Vai ler (somente leitura):\n- Win32_Processor\n- Win32_OperatingSystem\n- Win32_VideoController\n- Win32_LogicalDisk\nNenhuma configuração será alterada.";

    public override string Apply(string stateDir)
    {
        var sb = new StringBuilder();
        try { sb.AppendLine(Run("powershell", "-NoProfile -Command \"Get-CimInstance Win32_Processor | Select-Object -First 1 Name,NumberOfCores,NumberOfLogicalProcessors | Format-List | Out-String -Width 200\"")); } catch (Exception ex) { sb.AppendLine("CPU: " + ex.Message); }
        try { sb.AppendLine(Run("powershell", "-NoProfile -Command \"Get-CimInstance Win32_OperatingSystem | Select-Object Caption,TotalVisibleMemorySize,FreePhysicalMemory | Format-List | Out-String -Width 200\"")); } catch (Exception ex) { sb.AppendLine("OS/RAM: " + ex.Message); }
        try { sb.AppendLine(Run("powershell", "-NoProfile -Command \"Get-CimInstance Win32_VideoController | Select-Object -First 1 Name,DriverVersion | Format-List | Out-String -Width 200\"")); } catch (Exception ex) { sb.AppendLine("GPU: " + ex.Message); }
        try { sb.AppendLine(Run("powershell", "-NoProfile -Command \"Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | Select-Object DeviceID,Size,FreeSpace | Format-Table -AutoSize | Out-String -Width 200\"")); } catch (Exception ex) { sb.AppendLine("Disco: " + ex.Message); }
        return sb.ToString().Trim();
    }

    public override string Undo(string stateDir) => "Ação somente leitura.";
}

public sealed class DnsFlushAction : ZynxAction
{
    public override string Id => "clean.dns";
    public override string Name => "Limpar cache DNS";
    public override string Description => "Executa ipconfig /flushdns. Útil após mudar DNS ou quando há resolução travada.";
    public override string Risk => "low";
    public override bool Reversible => false;
    public override string Preview() => "Comando que será executado:\n\nipconfig /flushdns\n\nNão altera configurações permanentes.";
    public override string Apply(string stateDir) => Run("ipconfig", "/flushdns");
    public override string Undo(string stateDir) => "Não aplicável (cache será reconstruído naturalmente).";
}

public sealed class GameModeAction : ZynxAction
{
    public override string Id => "tweak.gamemode";
    public override string Name => "Modo de Jogo (Game Mode)";
    public override string Description => "Ativa/desativa Game Mode no registro do usuário atual. Faz backup do valor anterior.";
    public override string Risk => "low";
    public override bool Reversible => true;
    private const string KeyPath = @"Software\Microsoft\GameBar";
    private const string ValueName = "AutoGameModeEnabled";

    public override string Preview()
    {
        var current = ReadValue();
        return $"Registro: HKCU\\{KeyPath}\nValor: {ValueName}\nAtual: {current}\nNovo (Apply): 1 (ativado)\n\nBackup será salvo antes de alterar.\nUndo restaura o valor anterior.";
    }

    public override string Apply(string stateDir)
    {
        var before = ReadValue();
        SaveBackup(stateDir, Id, new { value = before });
        using var key = Registry.CurrentUser.CreateSubKey(KeyPath);
        key.SetValue(ValueName, 1, RegistryValueKind.DWord);
        return $"Game Mode ativado. Valor anterior: {before}. Backup salvo.";
    }

    public override string Undo(string stateDir)
    {
        var backup = LoadBackup(stateDir, Id);
        if (backup == null) return "Sem backup encontrado.";
        var data = backup.Value.GetProperty("data");
        if (data.TryGetProperty("value", out var v) && v.ValueKind == JsonValueKind.Number)
        {
            using var key = Registry.CurrentUser.CreateSubKey(KeyPath);
            key.SetValue(ValueName, v.GetInt32(), RegistryValueKind.DWord);
            return $"Valor restaurado para {v.GetInt32()}.";
        }
        using (var key = Registry.CurrentUser.CreateSubKey(KeyPath))
        {
            key.DeleteValue(ValueName, false);
        }
        return "Valor removido (estado original: ausente).";
    }

    private static string ReadValue()
    {
        using var key = Registry.CurrentUser.OpenSubKey(KeyPath);
        var v = key?.GetValue(ValueName);
        return v == null ? "(não definido)" : v.ToString() ?? "(null)";
    }
}

public sealed class PowerPlanAction : ZynxAction
{
    public override string Id => "tweak.powerplan";
    public override string Name => "Plano de energia: Alto desempenho";
    public override string Description => "Ativa o plano de Alto Desempenho. Salva o plano ativo anterior para desfazer.";
    public override string Risk => "low";
    public override bool Reversible => true;
    private const string HighPerformance = "8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c";

    public override string Preview()
    {
        var current = GetActiveScheme();
        return $"Plano ativo atual: {current}\nAplicar: {HighPerformance} (Alto desempenho)\n\nComando: powercfg /setactive {HighPerformance}\nBackup do plano anterior será salvo.\nUndo restaura o plano anterior.";
    }

    public override string Apply(string stateDir)
    {
        var before = GetActiveScheme();
        SaveBackup(stateDir, Id, new { scheme = before });
        Run("powercfg", $"/setactive {HighPerformance}");
        return $"Plano alterado para Alto desempenho. Anterior: {before}";
    }

    public override string Undo(string stateDir)
    {
        var backup = LoadBackup(stateDir, Id);
        if (backup == null) return "Sem backup encontrado.";
        var scheme = backup.Value.GetProperty("data").GetProperty("scheme").GetString();
        if (string.IsNullOrWhiteSpace(scheme) || !Guid.TryParse(scheme.Split(' ')[0], out _))
            return "Backup inválido.";
        var guid = scheme.Split(' ')[0];
        Run("powercfg", $"/setactive {guid}");
        return $"Plano restaurado: {guid}";
    }

    private static string GetActiveScheme()
    {
        try { return Run("powercfg", "/getactivescheme"); }
        catch { return "(desconhecido)"; }
    }
}

public sealed record RegSpec(RegistryHive Hive, string Key, string ValueName, object? NewValue, RegistryValueKind Kind, bool RequireExistingKey = false);

public sealed class RegistryTweak : ZynxAction
{
    private readonly string id;
    private readonly string name;
    private readonly string description;
    private readonly string risk;
    private readonly RegSpec[] specs;

    public RegistryTweak(string id, string name, string description, string risk, params RegSpec[] specs)
    {
        this.id = id; this.name = name; this.description = description; this.risk = risk; this.specs = specs;
    }

    public override string Id => id;
    public override string Name => name;
    public override string Description => description;
    public override string Risk => risk;
    public override bool Reversible => true;

    public override string Preview()
    {
        var sb = new StringBuilder();
        foreach (var s in specs)
        {
            var (exists, value, _) = Read(s);
            sb.AppendLine($"{HiveName(s.Hive)}\\{s.Key}");
            sb.AppendLine($"  {s.ValueName}: {(exists ? value ?? "(nulo)" : "(não definido)")}  ->  {s.NewValue}");
        }
        sb.AppendLine();
        sb.AppendLine("Backup dos valores atuais é salvo antes. Undo restaura (ou remove, se não existiam).");
        return sb.ToString().TrimEnd();
    }

    public override string Apply(string stateDir)
    {
        foreach (var s in specs.Where(x => x.RequireExistingKey))
        {
            using var baseKey = RegistryKey.OpenBaseKey(s.Hive, RegistryView.Default);
            using var probe = baseKey.OpenSubKey(s.Key, false);
            if (probe == null) throw new InvalidOperationException($"Chave não encontrada: {s.Key}. Nada foi alterado.");
        }
        var backup = specs.Select(s =>
        {
            var (exists, value, kind) = Read(s);
            return new { hive = s.Hive.ToString(), key = s.Key, name = s.ValueName, existed = exists, old = value, kind = kind.ToString() };
        }).ToArray();
        SaveBackup(stateDir, id, backup);
        foreach (var s in specs)
        {
            using var baseKey = RegistryKey.OpenBaseKey(s.Hive, RegistryView.Default);
            if (s.RequireExistingKey)
            {
                using var existing = baseKey.OpenSubKey(s.Key, true)
                    ?? throw new InvalidOperationException($"Chave não encontrada: {s.Key} (nada foi alterado nesta ação)");
                existing.SetValue(s.ValueName, s.NewValue ?? "", s.Kind);
            }
            else
            {
                using var key = baseKey.CreateSubKey(s.Key, true);
                key.SetValue(s.ValueName, s.NewValue ?? "", s.Kind);
            }
        }
        return $"Aplicado em {specs.Length} valor(es). Backup salvo em {Path.Combine(stateDir, "backups", id + ".json")}.";
    }

    public override string Undo(string stateDir)
    {
        var backup = LoadBackup(stateDir, id);
        if (backup == null) return "Sem backup encontrado.";
        var data = backup.Value.GetProperty("data");
        var restored = 0;
        foreach (var el in data.EnumerateArray())
        {
            var hive = Enum.Parse<RegistryHive>(el.GetProperty("hive").GetString()!);
            var keyPath = el.GetProperty("key").GetString()!;
            var valueName = el.GetProperty("name").GetString()!;
            var existed = el.GetProperty("existed").GetBoolean();
            var kind = Enum.Parse<RegistryValueKind>(el.GetProperty("kind").GetString()!);
            using var baseKey = RegistryKey.OpenBaseKey(hive, RegistryView.Default);
            using var key = baseKey.CreateSubKey(keyPath, true);
            if (existed)
            {
                var oldEl = el.GetProperty("old");
                object value = kind == RegistryValueKind.DWord ? oldEl.GetInt32() : oldEl.GetString() ?? "";
                key.SetValue(valueName, value, kind);
            }
            else
            {
                key.DeleteValue(valueName, false);
            }
            restored++;
        }
        return $"Restaurado(s) {restored} valor(es).";
    }

    private static (bool Exists, object? Value, RegistryValueKind Kind) Read(RegSpec s)
    {
        using var baseKey = RegistryKey.OpenBaseKey(s.Hive, RegistryView.Default);
        using var key = baseKey.OpenSubKey(s.Key, false);
        if (key == null) return (false, null, s.Kind);
        var v = key.GetValue(s.ValueName, null, RegistryValueOptions.DoNotExpandEnvironmentNames);
        if (v == null) return (false, null, s.Kind);
        return (true, v, key.GetValueKind(s.ValueName));
    }

    private static string HiveName(RegistryHive h) => h switch
    {
        RegistryHive.LocalMachine => "HKLM",
        RegistryHive.CurrentUser => "HKCU",
        _ => h.ToString()
    };
}
