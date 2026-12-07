// Turni 2027 – widget per la schermata Home dell'iPhone (iOS 17 o successivo).

import SwiftUI
import WidgetKit

@main
struct TurniWidgetsBundle: WidgetBundle {
    var body: some Widget {
        CalendarioWidget()
        MensaWidget()
    }
}
