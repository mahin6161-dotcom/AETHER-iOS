import SwiftUI

struct ContentView: View {
    var body: some View {
        Text("AETHER Music Player")
            .font(.custom("Montserrat-Bold", size: 24))
            .foregroundColor(.aetherWhite)
            .padding(40)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.aetherBlack)
    }
}
