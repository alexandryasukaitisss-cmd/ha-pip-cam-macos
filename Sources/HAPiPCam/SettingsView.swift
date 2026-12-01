import AppKit
import SwiftUI

struct SettingsView: View {
    @ObservedObject var updater: GitHubCommitUpdater
    @State private var draft: AppSettings
    @State private var tokenInput = ""
    @State private var hasKeychainToken = HomeAssistantToken.hasKeychainToken()
    @AppStorage("HAPiPCamBackgroundAudio") private var backgroundAudio = true
    @AppStorage(AppLanguage.defaultsKey) private var appLanguage = AppLanguage.system.rawValue
    let onSave: (AppSettings, String) -> Void
    let onCancel: () -> Void
    var onLanguageChanged: (() -> Void)? = nil

    init(
        draft: AppSettings,
        updater: GitHubCommitUpdater,
        onSave: @escaping (AppSettings, String) -> Void,
        onCancel: @escaping () -> Void,
        onLanguageChanged: (() -> Void)? = nil
    ) {
        self.updater = updater
        _draft = State(initialValue: draft)
        self.onSave = onSave
        self.onCancel = onCancel
        self.onLanguageChanged = onLanguageChanged
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Form {
                generalSection
                streamSection
                homeAssistantSection
                windowSection
                motionSection
                updatesSection
            }
            .formStyle(.grouped)

            footerButtons
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
        }
        .frame(width: 600, height: 670)
        .id(appLanguage)
        .onChange(of: appLanguage) { _, _ in
            onLanguageChanged?()
        }
    }

    private var generalSection: some View {
        Section(L("General", "Общие")) {
            LabeledContent(L("Language", "Язык интерфейса")) {
                Picker(L("Language", "Язык интерфейса"), selection: $appLanguage) {
                    ForEach(AppLanguage.allCases) { lang in
                        Text(lang.title).tag(lang.rawValue)
                    }
                }
                .labelsHidden()
                .frame(width: 160)
            }
        }
    }

    private var streamSection: some View {
        Section {
            LabeledContent(L("Camera Name", "Название камеры")) {
                TextField(L("Front Door", "Входная дверь"), text: $draft.cameraName)
                    .textFieldStyle(.roundedBorder)
            }
            LabeledContent(L("HLS Stream URL", "URL HLS-потока")) {
                TextField("http://127.0.0.1:1984/api/stream.m3u8?src=front_door", text: $draft.streamURL)
                    .textFieldStyle(.roundedBorder)
                    .monospacedDigit()
            }
        } header: {
            Text(L("Live Stream (go2rtc / HLS)", "Прямой эфир (go2rtc / HLS)"))
        } footer: {
            Text(L("Example: http://127.0.0.1:1984/api/stream.m3u8?src=front_door", "Пример: http://127.0.0.1:1984/api/stream.m3u8?src=front_door"))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var homeAssistantSection: some View {
        Section(L("Home Assistant (Optional)", "Home Assistant (опционально)")) {
            LabeledContent(L("Base URL", "Адрес сервера")) {
                TextField("http://homeassistant.local:8123", text: $draft.haBaseURL)
                    .textFieldStyle(.roundedBorder)
                    .monospacedDigit()
            }
            LabeledContent(L("Access Token", "Токен доступа")) {
                HStack(spacing: 6) {
                    SecureField(tokenPlaceholder, text: $tokenInput)
                        .textFieldStyle(.roundedBorder)
                    if hasKeychainToken {
                        Button(L("Clear", "Очистить")) {
                            HomeAssistantToken.deleteKeychain()
                            hasKeychainToken = false
                            tokenInput = ""
                        }
                    }
                }
            }
            LabeledContent(L("Fallback Token File", "Резервный файл токена")) {
                TextField("~/.config/ha-pip-cam/token", text: $draft.tokenPath)
                    .textFieldStyle(.roundedBorder)
                    .monospacedDigit()
            }
            LabeledContent(L("Camera Entity", "Объект камеры")) {
                TextField("camera.front_door", text: $draft.cameraEntity)
                    .textFieldStyle(.roundedBorder)
            }
            LabeledContent(L("Temperature Sensor", "Датчик температуры")) {
                TextField("sensor.room_temperature", text: $draft.temperatureEntity)
                    .textFieldStyle(.roundedBorder)
            }
            LabeledContent(L("Humidity Sensor", "Датчик влажности")) {
                TextField("sensor.room_humidity", text: $draft.humidityEntity)
                    .textFieldStyle(.roundedBorder)
            }
        }
    }

    private var windowSection: some View {
        Section(L("Window & Audio", "Окно и звук")) {
            Toggle(L("Show PiP window on launch", "Показывать PiP-окно при запуске"), isOn: $draft.showOnLaunch)
            Toggle(L("Float above all windows", "Поверх всех окон"), isOn: $draft.floatOnTop)
            Toggle(L("Visible on all Spaces (including full-screen)", "Показывать на всех рабочих столах (включая полный экран)"), isOn: $draft.allSpaces)
            Toggle(L("Keep audio playing when window is hidden", "Не выключать звук при скрытии окна"), isOn: $backgroundAudio)
        }
    }

    private var motionSection: some View {
        Section(L("Motion & Menu Bar", "Движение и строка меню")) {
            Toggle(L("Send macOS notification on motion", "Отправлять уведомление macOS при движении"), isOn: $draft.notifyOnMotion)
            Toggle(L("Auto-open PiP panel on motion", "Автоматически открывать PiP при движении"), isOn: $draft.showOnMotion)
            Toggle(L("Show temperature & humidity in menu bar", "Показывать температуру и влажность в строке меню"), isOn: $draft.climateInMenuBar)
        }
    }

    private var updatesSection: some View {
        Section(L("Updates", "Обновления")) {
            CommitUpdateRowView(updater: updater)
        }
    }

    private var footerButtons: some View {
        HStack {
            Text(L("Global shortcut: ⌃⌥C", "Глобальная клавиша: ⌃⌥C"))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
            Spacer()
            Button(L("Cancel", "Отмена"), action: onCancel)
                .keyboardShortcut(.cancelAction)
            Button(L("Save", "Сохранить")) {
                onSave(draft, tokenInput)
            }
            .keyboardShortcut(.defaultAction)
        }
    }

    private var tokenPlaceholder: String {
        hasKeychainToken
            ? L("Token stored in Keychain (leave blank to keep)", "Токен сохранён в Связке ключей (оставьте пустым)")
            : L("Long-Lived Access Token", "Long-Lived Access Token")
    }
}

@MainActor
final class SettingsWindowController: NSWindowController {
    private let onSave: (AppSettings, String) -> Void

    init(settings: AppSettings, updater: GitHubCommitUpdater, onSave: @escaping (AppSettings, String) -> Void) {
        self.onSave = onSave
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 600, height: 670),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = L("HA PiP Cam Settings", "Настройки HA PiP Cam")
        window.isReleasedWhenClosed = false
        window.center()
        super.init(window: window)
        window.contentViewController = NSHostingController(
            rootView: SettingsView(
                draft: settings,
                updater: updater,
                onSave: { [weak self] newSettings, newToken in
                    self?.onSave(newSettings, newToken)
                    self?.close()
                },
                onCancel: { [weak self] in
                    self?.close()
                },
                onLanguageChanged: { [weak window] in
                    window?.title = L("HA PiP Cam Settings", "Настройки HA PiP Cam")
                }
            )
        )
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func show() {
        window?.title = L("HA PiP Cam Settings", "Настройки HA PiP Cam")
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
