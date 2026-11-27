import AppIntents
import TideShared

struct TideWidgetIntents: AppIntentsPackage {
    static var includedPackages: [any AppIntentsPackage.Type] { [TideSharedIntents.self] }
}
