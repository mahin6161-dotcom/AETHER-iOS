import SwiftUI

struct ContentView: View {
    var body: some View {
        Text("AETHER Music Player")
            .font(.Montserrat.bold.size(24))  // This is invalid - size() is not a Font method
            .foregroundColor(.aetherWhite)
            .padding(40)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.aetherBlack)
    }
}