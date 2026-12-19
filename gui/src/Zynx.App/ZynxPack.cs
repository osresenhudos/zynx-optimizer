using Microsoft.Win32;

namespace Zynx.App;

/// <summary>
/// Catálogo portado do Zynx Optimizer (AGPLv3): os mesmos ajustes, com descrições
/// honestas de ganho e risco. Duplicatas já presentes no catálogo base foram omitidas.
/// </summary>
public static class ZynxPack
{
    private static RegSpec Hkcu(string key, string name, object value, RegistryValueKind kind = RegistryValueKind.DWord)
        => new(RegistryHive.CurrentUser, key, name, value, kind);

    private static RegSpec Hklm(string key, string name, object value, RegistryValueKind kind = RegistryValueKind.DWord)
        => new(RegistryHive.LocalMachine, key, name, value, kind);

    private static RegSpec Svc(string service, int start = 4)
        => new(RegistryHive.LocalMachine, @"SYSTEM\CurrentControlSet\Services\" + service, "Start", start, RegistryValueKind.DWord, true);

    public static IEnumerable<ZynxAction> Build()
    {
        const string ContentDelivery = @"Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager";
        const string ExplorerAdvanced = @"Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced";
        const string Multimedia = @"SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile";

        yield return new RegistryTweak(
            "tweak.gamedvr", "Gravação em segundo plano (Game DVR)",
            "Impede o Windows de gravar clipes em segundo plano durante o jogo. Menos uso de GPU e disco; perde a gravação automática do Xbox.",
            "low",
            Hkcu(@"System\GameConfigStore", "GameDVR_Enabled", 0),
            Hkcu(@"Software\Microsoft\Windows\CurrentVersion\GameDVR", "AppCaptureEnabled", 0),
            Hklm(@"SOFTWARE\Policies\Microsoft\Windows\GameDVR", "AllowGameDVR", 0));

        yield return new RegistryTweak(
            "perf.backgroundapps", "Apps da Loja em segundo plano",
            "Impede apps da Microsoft Store de rodar escondidos. Libera um pouco de CPU e RAM; alguns apps deixam de notificar fechados.",
            "low",
            Hkcu(@"Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications", "GlobalUserDisabled", 1));

        yield return new RegistryTweak(
            "perf.deliveryopt", "Delivery Optimization sem upload",
            "O Windows deixa de usar sua internet para enviar atualizações a outros PCs. Não muda FPS; pode reduzir lag de rede.",
            "low",
            Hklm(@"SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization", "DODownloadMode", 0));

        yield return new RegistryTweak(
            "privacy.ads", "Anúncios, sugestões e apps automáticos",
            "Desliga ID de publicidade, sugestões no Iniciar/Configurações, dicas e a reinstalação silenciosa de apps patrocinados.",
            "low",
            Hkcu(@"Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo", "Enabled", 0),
            Hkcu(ContentDelivery, "SubscribedContent-338388Enabled", 0),
            Hkcu(ContentDelivery, "SubscribedContent-338389Enabled", 0),
            Hkcu(ContentDelivery, "SubscribedContent-353694Enabled", 0),
            Hkcu(ContentDelivery, "SubscribedContent-353696Enabled", 0),
            Hkcu(ContentDelivery, "SubscribedContent-310093Enabled", 0),
            Hkcu(ContentDelivery, "SilentInstalledAppsEnabled", 0),
            Hkcu(ContentDelivery, "SystemPaneSuggestionsEnabled", 0),
            Hkcu(ContentDelivery, "SoftLandingEnabled", 0),
            Hkcu(ContentDelivery, "OemPreInstalledAppsEnabled", 0),
            Hkcu(ContentDelivery, "PreInstalledAppsEnabled", 0),
            Hkcu(ExplorerAdvanced, "ShowSyncProviderNotifications", 0));

        yield return new RegistryTweak(
            "perf.stickykeys", "Pop-ups de Teclas de Aderência/Filtro",
            "Evita o aviso que aparece no meio do jogo ao apertar Shift 5 vezes. Não muda FPS; evita sair do jogo sem querer.",
            "low",
            Hkcu(@"Control Panel\Accessibility\StickyKeys", "Flags", "506", RegistryValueKind.String),
            Hkcu(@"Control Panel\Accessibility\Keyboard Response", "Flags", "122", RegistryValueKind.String),
            Hkcu(@"Control Panel\Accessibility\ToggleKeys", "Flags", "58", RegistryValueKind.String));

        yield return new RegistryTweak(
            "perf.visualfx", "Efeitos visuais e animações",
            "Menus sem atraso, sem animação de janelas e da barra. Só vale depois de sair e entrar no Windows; ganho maior em PC fraco.",
            "low",
            Hkcu(@"Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects", "VisualFXSetting", 2),
            Hkcu(@"Control Panel\Desktop\WindowMetrics", "MinAnimate", "0", RegistryValueKind.String),
            Hkcu(ExplorerAdvanced, "TaskbarAnimations", 0),
            Hkcu(@"Software\Microsoft\Windows\DWM", "EnableAeroPeek", 0));

        yield return new RegistryTweak(
            "privacy.telemetrypolicy", "Telemetria ao mínimo (política)",
            "Define AllowTelemetry=0 por política de grupo. Requer administrador.",
            "medium",
            Hklm(@"SOFTWARE\Policies\Microsoft\Windows\DataCollection", "AllowTelemetry", 0));

        yield return new RegistryTweak(
            "tweak.widgets", "Sem Widgets, Copilot e sugestões da busca",
            "Remove processos em segundo plano (Widgets, Copilot) e sugestões da internet na busca do Iniciar. Libera RAM e CPU.",
            "low",
            Hklm(@"SOFTWARE\Policies\Microsoft\Dsh", "AllowNewsAndInterests", 0),
            Hkcu(ExplorerAdvanced, "TaskbarDa", 0),
            Hkcu(@"Software\Policies\Microsoft\Windows\WindowsCopilot", "TurnOffWindowsCopilot", 1),
            Hkcu(@"Software\Policies\Microsoft\Windows\Explorer", "DisableSearchBoxSuggestions", 1));

        yield return new RegistryTweak(
            "tweak.mmcss", "Prioridade multimídia para jogos (MMCSS)",
            "Remove o limite de rede para multimídia e dá prioridade de CPU/GPU às tarefas de jogo. Ganho pequeno e incerto; vale medir.",
            "low",
            Hklm(Multimedia, "NetworkThrottlingIndex", -1),
            Hklm(Multimedia, "SystemResponsiveness", 10),
            Hklm(Multimedia + @"\Tasks\Games", "GPU Priority", 8),
            Hklm(Multimedia + @"\Tasks\Games", "Priority", 6),
            Hklm(Multimedia + @"\Tasks\Games", "Scheduling Category", "High", RegistryValueKind.String),
            Hklm(Multimedia + @"\Tasks\Games", "SFIO Priority", "High", RegistryValueKind.String));

        yield return new RegistryTweak(
            "tweak.fullscreen", "Tela cheia exclusiva",
            "Faz jogos em tela cheia usarem o modo exclusivo em vez do modo janela otimizado. Pode reduzir input lag; alt-tab pode ficar mais lento.",
            "low",
            Hkcu(@"System\GameConfigStore", "GameDVR_FSEBehaviorMode", 2),
            Hkcu(@"System\GameConfigStore", "GameDVR_HonorUserFSEBehaviorMode", 1),
            Hkcu(@"System\GameConfigStore", "GameDVR_DXGIHonorFSEWindowsCompatible", 1),
            Hkcu(@"System\GameConfigStore", "GameDVR_EFSEFeatureFlags", 0));

        yield return new RegistryTweak(
            "tweak.mouseaccel", "Desativar aceleração do mouse",
            "Mira consistente: o cursor passa a ser proporcional ao movimento. NÃO aumenta FPS; muda a sensação do mouse. Vale após sair e entrar no Windows.",
            "low",
            Hkcu(@"Control Panel\Mouse", "MouseSpeed", "0", RegistryValueKind.String),
            Hkcu(@"Control Panel\Mouse", "MouseThreshold1", "0", RegistryValueKind.String),
            Hkcu(@"Control Panel\Mouse", "MouseThreshold2", "0", RegistryValueKind.String));

        yield return new RegistryTweak(
            "tweak.hags", "Agendamento de GPU por hardware (HAGS)",
            "A GPU gerencia a própria memória de vídeo. Em alguns PCs ajuda, em outros piora. Precisa reiniciar e de GPU/driver compatíveis.",
            "medium",
            Hklm(@"SYSTEM\CurrentControlSet\Control\GraphicsDrivers", "HwSchMode", 2));

        yield return new RegistryTweak(
            "tweak.vbs", "Integridade de memória (VBS/HVCI)",
            "Desliga a proteção baseada em virtualização. Pode dar alguns % a mais de FPS em certos jogos, mas REDUZ a proteção contra drivers maliciosos.",
            "medium",
            Hklm(@"SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity", "Enabled", 0));

        yield return new RegistryTweak(
            "tweak.nodriverwu", "Windows Update sem drivers",
            "Impede o Windows de trocar seu driver de vídeo por outro pior. Você passa a atualizar o driver manualmente no site do fabricante.",
            "low",
            Hklm(@"SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate", "ExcludeWUDriversInQualityUpdate", 1));

        yield return new RegistryTweak(
            "tweak.faststartup", "Desligar inicialização rápida",
            "Faz \"Desligar\" desligar de verdade (limpa drivers e RAM). Resolve bugs estranhos; deixa o boot um pouco mais lento.",
            "low",
            Hklm(@"SYSTEM\CurrentControlSet\Control\Session Manager\Power", "HiberbootEnabled", 0));

        yield return new RegistryTweak(
            "privacy.consumer", "Sem recursos de consumidor e Cortana",
            "Impede o Windows de instalar apps patrocinados sozinho e desliga a Cortana por política.",
            "low",
            Hklm(@"SOFTWARE\Policies\Microsoft\Windows\CloudContent", "DisableWindowsConsumerFeatures", 1),
            Hklm(@"SOFTWARE\Policies\Microsoft\Windows\CloudContent", "DisableSoftLanding", 1),
            Hklm(@"SOFTWARE\Policies\Microsoft\Windows\Windows Search", "AllowCortana", 0));

        yield return new RegistryTweak(
            "tweak.wureboot", "Windows Update sem reinício automático",
            "Evita reinício automático no meio de uma partida ou gravação. Você precisa reiniciar manualmente para concluir atualizações.",
            "low",
            Hklm(@"SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU", "NoAutoRebootWithLoggedOnUsers", 1));

        yield return new RegistryTweak(
            "perf.wer", "Relatório de erros do Windows",
            "O Windows deixa de coletar e preparar relatórios de travamento. Diagnóstico de crashes fica mais difícil.",
            "low",
            Hklm(@"SOFTWARE\Microsoft\Windows\Windows Error Reporting", "Disabled", 1));

        yield return new RegistryTweak(
            "tweak.priority",
            "Prioridade ao programa em primeiro plano",
            "Ajusta o agendador de CPU para favorecer a janela ativa (o jogo) com fatias de tempo curtas e fixas. Ganho pequeno e incerto.",
            "low",
            Hklm(@"SYSTEM\CurrentControlSet\Control\PriorityControl", "Win32PrioritySeparation", 38));

        yield return new RegistryTweak(
            "perf.ntfslastaccess", "NTFS sem \"último acesso\"",
            "Menos escritas pequenas no disco ao abrir arquivos. Alguns programas de backup antigos usam esse dado.",
            "low",
            Hklm(@"SYSTEM\CurrentControlSet\Control\FileSystem", "NtfsDisableLastAccessUpdate", -2147483647));

        yield return new RegistryTweak(
            "perf.powerthrottle", "Desligar Power Throttling",
            "Impede o Windows de limitar a CPU de processos em segundo plano. Útil em notebook na tomada; gasta mais bateria fora dela.",
            "low",
            Hklm(@"SYSTEM\CurrentControlSet\Control\Power\PowerThrottling", "PowerThrottlingOff", 1));

        yield return new RegistryTweak(
            "tweak.timer", "Resolução global do timer",
            "Restaura o timer de alta resolução do Windows 10 antigo. Ganho incerto; em notebook pode gastar mais bateria.",
            "low",
            Hklm(@"SYSTEM\CurrentControlSet\Control\Session Manager\kernel", "GlobalTimerResolutionRequests", 1));

        yield return new RegistryTweak(
            "tweak.explorer", "Explorer: extensões visíveis",
            "Conforto, não desempenho: mostra extensões de arquivo (ajuda a notar .exe falsos) e abre o Explorer em Este Computador.",
            "low",
            Hkcu(ExplorerAdvanced, "HideFileExt", 0),
            Hkcu(ExplorerAdvanced, "LaunchTo", 1));

        // Serviços raramente usados (só existem se o serviço existir no Windows)
        yield return new RegistryTweak(
            "service.mapsbroker", "Desativar Mapas offline (MapsBroker)",
            "Desativa o serviço de mapas baixados. Se você usa o app Mapas, não aplique.",
            "low", Svc("MapsBroker"));
        yield return new RegistryTweak(
            "service.retaildemo", "Desativar Modo demonstração de loja",
            "Desativa o serviço de demonstração usada em lojas. Raramente presente em PC doméstico.",
            "low", Svc("RetailDemo"));
        yield return new RegistryTweak(
            "service.fax", "Desativar Fax",
            "Desativa o serviço de fax. Se você usa modem de fax, não aplique.",
            "low", Svc("Fax"));
        yield return new RegistryTweak(
            "service.wmpnetwork", "Desativar compartilhamento do WMP",
            "Desativa o compartilhamento de mídia do Windows Media Player na rede.",
            "low", Svc("WMPNetworkSvc"));
    }
}
