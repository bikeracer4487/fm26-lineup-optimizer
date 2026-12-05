import LineupAppCore
import SwiftUI

/// Whom to loan out, where and on what terms; drawn in full by the next task of the plan.
public struct LoansScreen: View {
    let model: AppModel

    public init(model: AppModel) {
        self.model = model
    }

    public var body: some View {
        AdviceGate(state: model.adviceState, importLine: model.adviceImportLine) { _ in EmptyView() }
    }
}
