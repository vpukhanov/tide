import AppIntents
import TideShared

struct TideIntents: AppIntentsPackage {
    static var includedPackages: [any AppIntentsPackage.Type] { [TideSharedIntents.self] }
}
