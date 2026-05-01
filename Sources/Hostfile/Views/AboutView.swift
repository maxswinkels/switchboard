import SwiftUI

struct AboutView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 80, height: 80)

            VStack(spacing: 4) {
                Text("Switchboard")
                    .font(.title2)
                    .fontWeight(.bold)
                Text("Version 1.0")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Divider()
                .frame(width: 160)

            VStack(spacing: 4) {
                Text("Created by")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text("Max Swinkels")
                    .font(.callout)
                    .fontWeight(.medium)
            }

            Text("A simple hosts file manager for macOS.")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(30)
        .frame(width: 280)
    }
}
