import SwiftUI
import AppKit

class AppDelegate: NSObject, NSApplicationDelegate {
    var viewModel: HostsViewModel?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard let vm = viewModel, vm.hasUnsavedChanges else {
            return .terminateNow
        }

        let alert = NSAlert()
        alert.messageText = "Unsaved Changes"
        alert.informativeText = "You have unsaved changes. Do you want to save before quitting?"
        alert.addButton(withTitle: "Save & Quit")
        alert.addButton(withTitle: "Quit Without Saving")
        alert.addButton(withTitle: "Cancel")
        alert.alertStyle = .warning

        switch alert.runModal() {
        case .alertFirstButtonReturn:
            vm.save()
            return .terminateNow
        case .alertSecondButtonReturn:
            return .terminateNow
        default:
            return .terminateCancel
        }
    }
}

@main
struct SwitchboardApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var viewModel = HostsViewModel()
    @State private var showBackups = false

    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: viewModel)
                .onAppear {
                    appDelegate.viewModel = viewModel
                }
                .sheet(isPresented: $showBackups) {
                    BackupsView(onRestore: {
                        // Reload entries after a restore
                        viewModel.load()
                    })
                    .frame(minWidth: 650, minHeight: 450)
                }
        }
        .defaultSize(width: 520, height: 620)
        .commands {
            CommandGroup(after: .pasteboard) { }
            TextEditingCommands()
            CommandGroup(replacing: .appInfo) {
                Button("About Switchboard") {
                    AboutWindowController.shared.showWindow()
                }
            }
            CommandGroup(after: .newItem) {
                Button("Export Entries...") {
                    viewModel.exportEntries()
                }
                .keyboardShortcut("e", modifiers: [.command, .shift])

                Button("Import Entries...") {
                    viewModel.importEntries()
                }
                .keyboardShortcut("i", modifiers: [.command, .shift])

                Divider()

                Button("Manage IP Addresses...") {
                    viewModel.showManageIPs = true
                }
                .keyboardShortcut("p", modifiers: [.command, .shift])

                Button("Backups...") {
                    showBackups = true
                }
                .keyboardShortcut("b", modifiers: [.command, .shift])
            }
        }
    }
}
