import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PC
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    property var snapshot: ({errors: [], loading: true})
    property bool busy: false
    property double now: Date.now() / 1000
    property string commandError: ""
    readonly property bool stale: !snapshot.limits_checked_at || now - snapshot.limits_checked_at > 15
    readonly property string warning: commandError || (snapshot.errors || []).join("\n")
        || (!snapshot.loading && stale ? "Dados desatualizados. Aguardando nova consulta." : "")
    readonly property string shortText: pct(snapshot.txtort_remaining)
    readonly property string weeklyText: pct(snapshot.weekly_remaining)
    readonly property string shortLabel: snapshot.txtort_label || "5h"


    readonly property string backendPath: decodeURIComponent(Qt.resolvedUrl("../code/codex_backend.txt").toString().replace(/^file:\/\//, ""))
    readonly property string backendCommand: "/usr/bin/python3 " + quote(backendPath) + " --read"

    function refreshCodex(force) {
        if (busy) return;
        busy = true;
        executable.connectSource(backendCommand + (force ? " --refresh" : ""));
    }

    Plasma5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName);
            root.busy = false;
            try {
                if (data["exit code"] !== 0) throw new Error("backend");
                const result = JSON.parse(data.stdout);
                if (!result || typeof result !== "object" || Array.isArray(result)) throw new Error("format");
                root.snapshot = result;
                root.commandError = "";
            } catch (error) {
                root.commandError = "Não foi possível ler o monitor. Verifique Python 3 e Codex CLI.";
            }
        }
    }

    Timer {
        interval: 5000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: {
            root.now = Date.now() / 1000;
            root.refreshCodex();
        }
    }


    // ── Estado Gemini ──────────────────────────────────────────────────
    property var gemini: ({errors: [], loading: true})
    property bool geminiBusy: false
    property string geminiCmdErr: ""

    // ── Estado Claude ──────────────────────────────────────────────────
    property var claude: ({errors: [], loading: true})
    property bool claudeBusy: false
    property string claudeCmdErr: ""

    // ── Aba activa: 0 = Codex, 1 = Gemini, 2 = Claude ────────────────────────────
    property int activeTab: 0



    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property bool inPanel: [
        PlasmaCore.Types.TopEdge, PlasmaCore.Types.BottomEdge,
        PlasmaCore.Types.LeftEdge, PlasmaCore.Types.RightEdge
    ].indexOf(Plasmoid.location) !== -1

    // Propriedades derivadas Gemini
    readonly property var antigravityQuota: gemini.account_quota || ({})
    readonly property bool geminiStale: now - (antigravityQuota.checked_at || 0) > 75
    readonly property string geminiWarn: geminiCmdErr
        || (!gemini.loading && geminiStale ? "Dados da cota desatualizados." : "")
        || antigravityQuota.error || ""

    // Propriedades derivadas Claude
    readonly property bool claudeStale: !claude.limits_checked_at || now - claude.limits_checked_at > 900
    readonly property string claudeWarn: claudeCmdErr || (claude.errors || []).join("\n")
        || (!claude.loading && claudeStale ? "Dados desatualizados." : "")
    readonly property string claudeShortText: pct(claude.txtort_remaining)
    readonly property string claudeWeeklyText: pct(claude.weekly_remaining)
    readonly property string claudeShortLabel: claude.txtort_label || "5h"

    readonly property var selectedData: activeTab === 0 ? snapshot : activeTab === 1 ? gemini : claude
    readonly property string selectedName: ["Codex", "Antigravity", "Claude"][activeTab]
    readonly property string selectedIcon: Qt.resolvedUrl("../images/" + ["openai.svg", "google.svg", "claude.svg"][activeTab]).toString()
    readonly property string selectedWarning: activeTab === 0 ? warning : activeTab === 1 ? geminiWarn : claudeWarn
    readonly property string selectedShortLabel: activeTab === 0 ? shortLabel : activeTab === 1 ? "5h" : claudeShortLabel
    Plasmoid.icon: selectedIcon
    preferredRepresentation: inPanel ? compactRepresentation : fullRepresentation
    toolTipMainText: "Monitor de tokens · " + selectedName
    toolTipSubText: selectedData.loading ? "Conectando ao " + selectedName + "…"
        : activeTab === 1
        ? "Gemini · 5h: " + quotaPct(gemini.txtort_remaining) + " · Semanal: " + quotaPct(gemini.weekly_remaining)
          + (gemini.weekly_reset && !geminiStale ? "\nCota semanal renova em " + gemini.weekly_reset : "")
          + (geminiWarn ? "\n" + geminiWarn : "")
        : selectedShortLabel + ": " + pct(selectedData.txtort_remaining) + " disponível · 7d: "
          + pct(selectedData.weekly_remaining) + " disponível\n"
          + (selectedWarning || "Clique para detalhes e seleção do provedor")
    toolTipTextFormat: Text.PlainText

    function pct(value) {
        return value === null || value === undefined ? "—" : Math.round(value) + "%"
    }

    function quotaPct(value) {
        if (geminiStale || value === null || value === undefined) return "—"
        if (value > 0 && value < 0.1) return "<0,1%"
        if (value > 99.9 && value < 100) return ">99,9%"
        return value.toLocaleString(Qt.locale("pt_BR"), "f", 1) + "%"
    }

    function selectedPct(value) {
        return activeTab === 1 ? quotaPct(value) : pct(value)
    }

    function quote(value) {
        return "'" + value.replace(/'/g, "'\\''") + "'"
    }

    // ── Backends ───────────────────────────────────────────────────────
    readonly property string geminiBackend: decodeURIComponent(
        Qt.resolvedUrl("../code/backend.txt").toString().replace(/^file:\/\//, ""))
    readonly property string claudeBackend: decodeURIComponent(
        Qt.resolvedUrl("../code/claude_backend.txt").toString().replace(/^file:\/\//, ""))

    function refreshGemini(force) {
        if (geminiBusy) return
        geminiBusy = true
        geminiExec.connectSource("/usr/bin/python3 " + quote(geminiBackend) + " --read" + (force ? " --refresh" : ""))
    }

    function refreshClaude(force) {
        if (claudeBusy) return
        claudeBusy = true
        claudeExec.connectSource("/usr/bin/python3 -B " + quote(claudeBackend) + " --read" + (force ? " --refresh" : ""))
    }

    Plasma5Support.DataSource {
        id: geminiExec
        engine: "executable"
        connectedSources: []
        onNewData: function(src, data) {
            disconnectSource(src)
            root.geminiBusy = false
            try {
                if (data["exit code"] !== 0) throw new Error("backend")
                const r = JSON.parse(data.stdout)
                if (!r || typeof r !== "object" || Array.isArray(r)) throw new Error("fmt")
                root.gemini = r
                root.geminiCmdErr = ""
            } catch(_) {
                root.geminiCmdErr = "Não foi possível ler dados do Antigravity."
            }
        }
    }

    Plasma5Support.DataSource {
        id: claudeExec
        engine: "executable"
        connectedSources: []
        onNewData: function(src, data) {
            disconnectSource(src)
            root.claudeBusy = false
            try {
                if (data["exit code"] !== 0) throw new Error("backend")
                const r = JSON.parse(data.stdout)
                if (!r || typeof r !== "object" || Array.isArray(r)) throw new Error("fmt")
                root.claude = r
                root.claudeCmdErr = ""
            } catch(_) {
                root.claudeCmdErr = "Não foi possível ler métricas do Claude Code."
            }
        }
    }

    // Gemini atualiza a cada 5 s, Claude a cada 30 s
    Timer {
        interval: 5000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: { root.now = Date.now() / 1000; root.refreshGemini() }
    }
    Timer {
        interval: 30000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: root.refreshClaude()
    }

    // ══════════════════════════════════════════════════════════════════
    // Representação compacta (painel)
    // ══════════════════════════════════════════════════════════════════
    compactRepresentation: Item {
        Layout.minimumWidth: root.vertical ? 0 : 124
        Layout.preferredWidth: root.vertical ? 48 : 124
        Layout.minimumHeight: root.vertical ? 84 : 0
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: root.toolTipMainText
        Accessible.description: root.toolTipSubText
        Accessible.onPressAction: root.expanded = !root.expanded
        Keys.onSpacePressed: root.expanded = !root.expanded
        Keys.onReturnPressed: root.expanded = !root.expanded
        Rectangle {
            anchors.fill: parent; color: "transparent"; radius: 4
            border.width: parent.activeFocus ? 2 : 0
            border.color: Kirigami.Theme.highlightColor
        }
        GridLayout {
            anchors.centerIn: parent
            columns: root.vertical ? 1 : 2
            rowSpacing: 0; columnSpacing: Kirigami.Units.smallSpacing
            Image {
                source: root.selectedIcon
                Layout.preferredWidth: 28; Layout.preferredHeight: 28
                Layout.rowSpan: root.vertical ? 1 : 2
                Layout.alignment: Qt.AlignCenter
                sourceSize.width: 56; sourceSize.height: 56
            }
            PC.Label {
                text: root.selectedShortLabel + " " + root.selectedPct(root.selectedData.txtort_remaining)
                font: Kirigami.Theme.smallFont
                color: root.selectedWarning ? Kirigami.Theme.neutralTextColor : Kirigami.Theme.textColor
            }
            PC.Label {
                text: "7d " + root.selectedPct(root.selectedData.weekly_remaining)
                font: Kirigami.Theme.smallFont
                color: root.selectedWarning ? Kirigami.Theme.neutralTextColor : Kirigami.Theme.textColor
            }
        }
        MouseArea {
            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
            onClicked: root.expanded = !root.expanded
        }
    }

    // ══════════════════════════════════════════════════════════════════
    // Representação completa (popup)
    // ══════════════════════════════════════════════════════════════════
    fullRepresentation: Item {
        Layout.minimumWidth: 380
        Layout.preferredWidth: 420
        Layout.minimumHeight: 500
        Layout.preferredHeight: 580

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Kirigami.Units.largeSpacing
            spacing: 0

            // ── Abas ──────────────────────────────────────────────────
            PC.TabBar {
                id: tabBar
                Layout.fillWidth: true
                currentIndex: root.activeTab
                onCurrentIndexChanged: root.activeTab = currentIndex

                PC.TabButton {
                    text: "Codex"
                    icon.source: Qt.resolvedUrl("../images/openai.svg")
                }
                PC.TabButton {
                    text: "Antigravity"
                    icon.source: Qt.resolvedUrl("../images/google.svg")
                }
                PC.TabButton {
                    text: "Claude"
                    icon.source: Qt.resolvedUrl("../images/claude.svg")
                }
            }

            // ── Conteúdo das abas ─────────────────────────────────────
            StackLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: root.activeTab
                PC.ScrollView {
                    id: codexScroll
                    contentWidth: availableWidth
            ColumnLayout {
                width: codexScroll.availableWidth
                spacing: Kirigami.Units.largeSpacing
                Kirigami.Heading {
                    text: "Codex · OpenAI"
                    level: 2
                    Layout.fillWidth: true
                }
                PC.Label {
                    text: "Codex / ChatGPT · Plano " + (root.snapshot.plan || "—")
                    opacity: 0.7
                    Layout.fillWidth: true
                }
                GridLayout {
                    columns: 2
                    Layout.fillWidth: true
                    columnSpacing: Kirigami.Units.largeSpacing
                    rowSpacing: Kirigami.Units.smallSpacing
                    PC.Label { text: "Tokens acumulados"; Layout.fillWidth: true }
                    PC.Label { text: root.snapshot.lifetime_tokens || "—"; font.bold: true }
                    PC.Label { text: "Último dia informado"; Layout.fillWidth: true }
                    PC.Label { text: root.snapshot.daily_tokens || "—"; font.bold: true }
                    PC.Label { text: root.snapshot.daily_date || "—"; opacity: 0.65; Layout.columnSpan: 2 }
                }
                PC.Label { text: "Limites disponíveis"; font.bold: true }
                Repeater {
                    model: root.snapshot.quotas || []
                    delegate: ColumnLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: Kirigami.Units.smallSpacing
                        PC.Label {
                            text: modelData.title + " · " + root.pct(modelData.remaining) + " disponível"
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                        }
                        PC.ProgressBar {
                            Layout.fillWidth: true
                            from: 0
                            to: 100
                            value: modelData.remaining === null ? 0 : modelData.remaining
                        }
                        PC.Label {
                            text: "Renova em " + modelData.resets
                            opacity: 0.7
                            font: Kirigami.Theme.smallFont
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                        }
                    }
                }
                PC.Label {
                    text: "Créditos adicionais: " + (root.snapshot.credits || "não informado")
                    Layout.fillWidth: true
                }
                PC.Label {
                    text: "Os percentuais indicam o uso disponível no plano. Datas no horário local."
                    font: Kirigami.Theme.smallFont
                    opacity: 0.7
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                }
                PC.Label {
                    text: root.snapshot.loading ? "Conectando à conta…" : root.snapshot.limits_checked_at
                        ? "Limites consultados às " + new Date(root.snapshot.limits_checked_at * 1000).toLocaleTimeString(Qt.locale(), "HH:mm:ss") + " · a cada 5 s"
                        : "Aguardando dados da conta · a cada 5 s"
                    font: Kirigami.Theme.smallFont
                    opacity: 0.7
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                }
                PC.Label {
                    visible: root.warning.length > 0
                    text: root.warning
                    color: Kirigami.Theme.neutralTextColor
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                }
                RowLayout {
                    Layout.fillWidth: true
                    PC.Button {
                        text: "Atualizar"
                        icon.name: "view-refresh"
                        enabled: !root.busy
                        onClicked: root.refreshCodex(true)
                    }
                    PC.Button {
                        text: "Painel da conta"
                        icon.name: "internet-services"
                        onClicked: Qt.openUrlExternally("https://chatgpt.com/codex/settings/usage")
                    }
                }
            }
                }
                PC.ScrollView {
                    id: geminiScroll
                    contentWidth: availableWidth
                ColumnLayout {

                    width: geminiScroll.availableWidth
                    spacing: Kirigami.Units.largeSpacing

                    Kirigami.Heading { text: "Cota do Google Antigravity"; level: 2; Layout.fillWidth: true }

                    Repeater {
                        model: root.geminiStale ? [] : root.antigravityQuota.groups || []
                        delegate: ColumnLayout {
                            id: quotaGroup
                            required property var modelData
                            Layout.fillWidth: true
                            PC.Label { text: modelData.name; font.bold: true; Layout.fillWidth: true }
                            Repeater {
                                model: quotaGroup.modelData.quotas
                                delegate: ColumnLayout {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    PC.Label {
                                        text: modelData.title + " · " + (modelData.remaining === null
                                            ? "saldo indisponível" : root.quotaPct(modelData.remaining) + " disponível")
                                        Layout.fillWidth: true
                                    }
                                    PC.ProgressBar {
                                        visible: modelData.remaining !== null
                                        Layout.fillWidth: true; from: 0; to: 100
                                        value: visible ? modelData.remaining : 0
                                    }
                                    PC.Label {
                                        text: modelData.reset ? "Renova em " + modelData.reset : "Data de renovação indisponível"
                                        opacity: 0.7; font: Kirigami.Theme.smallFont
                                        Layout.fillWidth: true
                                    }
                                }
                            }
                        }
                    }

                    PC.Label {
                        visible: root.geminiWarn.length > 0 || root.gemini.loading
                        text: root.gemini.loading ? "Consultando cota…" : root.geminiWarn
                        color: Kirigami.Theme.neutralTextColor
                        Layout.fillWidth: true; wrapMode: Text.WordWrap
                    }

                    PC.Label {
                        visible: root.antigravityQuota.checked_at > 0 && !root.geminiStale
                        text: visible ? "Cota consultada às " + new Date(root.antigravityQuota.checked_at * 1000).toLocaleTimeString(Qt.locale(), "HH:mm:ss") : ""
                        font: Kirigami.Theme.smallFont; opacity: 0.7
                        Layout.fillWidth: true
                    }

                    Kirigami.Heading { text: "Tokens registrados localmente pelo CLI"; level: 3; Layout.fillWidth: true }

                    PC.Label {
                        text: "Modelo local: " + (root.gemini.plan || "—")
                        font.bold: true; opacity: 0.9; Layout.fillWidth: true
                    }

                    GridLayout {
                        columns: 2; Layout.fillWidth: true
                        columnSpacing: Kirigami.Units.largeSpacing
                        rowSpacing: Kirigami.Units.smallSpacing

                        PC.Label { text: "Tokens acumulados"; Layout.fillWidth: true }
                        PC.Label { text: root.gemini.lifetime_tokens || "—"; font.bold: true }

                        PC.Label { text: "Tokens hoje (" + (root.gemini.daily_date || "—") + ")"; Layout.fillWidth: true }
                        PC.Label { text: root.gemini.daily_tokens || "—"; font.bold: true }

                        PC.Label { text: "Último turno (in / out)"; Layout.fillWidth: true }
                        PC.Label {
                            text: (root.gemini.session_input || "—") + " / " + (root.gemini.session_output || "—")
                            font.bold: true
                        }

                        PC.Label { text: "Cache lido"; Layout.fillWidth: true }
                        PC.Label { text: root.gemini.session_cached || "—"; font.bold: true }
                    }

                    PC.Label {
                        visible: text.length > 0
                        text: (root.gemini.errors || []).join("\n")
                        color: Kirigami.Theme.neutralTextColor
                        Layout.fillWidth: true; wrapMode: Text.WordWrap
                    }

                    RowLayout {
                        Layout.fillWidth: true; spacing: Kirigami.Units.largeSpacing
                        PC.Button {
                            text: "Atualizar"; icon.name: "view-refresh"
                            enabled: !root.geminiBusy
                            onClicked: root.refreshGemini(true)
                        }
                        PC.Button {
                            text: "Como consultar a cota"; icon.name: "internet-services"
                            onClicked: Qt.openUrlExternally("https://antigravity.google/docs/models#select-a-model")
                        }
                    }
                }
                }
                PC.ScrollView {
                    id: claudeScroll
                    contentWidth: availableWidth
                ColumnLayout {

                    width: claudeScroll.availableWidth
                    spacing: Kirigami.Units.largeSpacing

                    Kirigami.Heading { text: "Claude (Anthropic)"; level: 2; Layout.fillWidth: true }

                    PC.Label {
                        text: (root.claude.email || "—") + " · Plano " + (root.claude.plan || "—")
                        opacity: 0.8; Layout.fillWidth: true
                    }

                    GridLayout {
                        columns: 2; Layout.fillWidth: true
                        columnSpacing: Kirigami.Units.largeSpacing
                        rowSpacing: Kirigami.Units.smallSpacing

                        PC.Label { text: "Tokens locais (Claude Code)"; Layout.fillWidth: true }
                        PC.Label { text: root.claude.lifetime_tokens || "—"; font.bold: true }

                        PC.Label { text: "Hoje (" + (root.claude.daily_date || "—") + ")"; Layout.fillWidth: true }
                        PC.Label { text: root.claude.daily_tokens || "—"; font.bold: true }
                    }

                    PC.Label { text: "Limites disponíveis"; font.bold: true; Layout.topMargin: Kirigami.Units.smallSpacing }

                    Repeater {
                        model: root.claude.quotas || []
                        delegate: ColumnLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: Kirigami.Units.smallSpacing
                            PC.Label {
                                text: modelData.title + " · " + root.pct(modelData.remaining) + " disponível"
                                Layout.fillWidth: true; wrapMode: Text.WordWrap
                            }
                            PC.ProgressBar {
                                Layout.fillWidth: true; from: 0; to: 100
                                value: modelData.remaining === null ? 0 : modelData.remaining
                            }
                            PC.Label {
                                text: "Renova em " + modelData.resets
                                opacity: 0.7; font: Kirigami.Theme.smallFont
                                Layout.fillWidth: true; wrapMode: Text.WordWrap
                            }
                        }
                    }

                    PC.Label {
                        visible: !!(root.claude.breakdown)
                        text: "Uso semanal por modelo: " + (root.claude.breakdown || "")
                        Layout.fillWidth: true; wrapMode: Text.WordWrap
                    }

                    PC.Label {
                        text: "Créditos extras: " + (root.claude.credits || "não informado")
                        Layout.fillWidth: true
                    }

                    PC.Label {
                        text: root.claude.loading ? "Conectando…"
                            : root.claude.limits_checked_at
                            ? "Atualizado às " + new Date(root.claude.limits_checked_at * 1000).toLocaleTimeString(Qt.locale(), "HH:mm:ss") + " · a cada 30 s"
                            : "Aguardando dados · a cada 30 s"
                        font: Kirigami.Theme.smallFont; opacity: 0.7
                        Layout.fillWidth: true; wrapMode: Text.WordWrap
                    }

                    PC.Label {
                        visible: root.claudeWarn.length > 0
                        text: root.claudeWarn
                        color: Kirigami.Theme.neutralTextColor
                        Layout.fillWidth: true; wrapMode: Text.WordWrap
                    }

                    RowLayout {
                        Layout.fillWidth: true; spacing: Kirigami.Units.largeSpacing
                        PC.Button {
                            text: "Atualizar"; icon.name: "view-refresh"
                            enabled: !root.claudeBusy
                            onClicked: root.refreshClaude(true)
                        }
                        PC.Button {
                            text: "Painel Claude"; icon.name: "internet-services"
                            onClicked: Qt.openUrlExternally("https://claude.ai/settings/usage")
                        }
                    }
                }
                }
            }
        }
    }
}
