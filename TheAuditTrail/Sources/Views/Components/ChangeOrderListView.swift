import SwiftUI

struct ChangeOrderListView: View {
    @EnvironmentObject var closerVM: CloserViewModel

    var body: some View {
        NavigationStack {
            List {
                if let order = closerVM.changeOrder {
                    Section {
                        ChangeOrderPreviewView(
                            changeOrder: order,
                            signatureLink: closerVM.signatureLink
                        )
                    }
                } else {
                    ContentUnavailableView(
                        "No Change Orders",
                        systemImage: "doc.text.magnifyingglass",
                        description: Text("Record a voice note and run an audit to generate change orders.")
                    )
                }
            }
            .navigationTitle("Change Orders")
        }
    }
}
