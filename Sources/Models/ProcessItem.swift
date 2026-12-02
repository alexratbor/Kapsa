import Foundation

enum ProcessStatus: Equatable {
    case pending
    case inProgress
    case completed
    case failed(String)
}

struct ProcessItem: Identifiable {
    let id = UUID()
    let relativePath: String
    let sourceURL: URL
    let destinationURL: URL
    var status: ProcessStatus = .pending
    var sizeBytes: Int64 = 0
}
