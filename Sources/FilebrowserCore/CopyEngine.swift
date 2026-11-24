import Darwin
import Foundation

/// Copies, moves and duplicates items with `copyfile(3)`, always via a temporary name (KTD8, R38, R43, R44).
public struct CopyEngine: Sendable {
    /// The answer options of the conflict question (AS15).
    public enum Choice: Equatable, Sendable { case stop, skip, replace, keepBoth }

    /// A choice, optionally for all remaining conflicts.
    public struct Answer: Equatable, Sendable {
        public let choice: Choice
        public let forAll: Bool

        public init(_ choice: Choice, forAll: Bool = false) {
            self.choice = choice
            self.forAll = forAll
        }
    }

    /// An existing item in the way of a source.
    public struct Conflict: Equatable, Sendable {
        public let source: URL
        public let existing: URL
        /// The volume has no trash: Replace removes the original for good.
        public let replaceIsPermanent: Bool
        /// Items still to come after this one, for showing "for all".
        public let remaining: Int
    }

    /// Progress over the whole operation.
    public struct Progress: Equatable, Sendable {
        public var completedBytes: Int64 = 0, totalBytes: Int64 = 0
        public var completedFiles = 0, totalFiles = 0

        /// Done as a fraction from 0 to 1.
        public var fraction: Double { totalBytes > 0 ? Double(completedBytes) / Double(totalBytes) : (totalFiles > 0 ? Double(completedFiles) / Double(totalFiles) : 1) }
    }

    /// Why an item did not arrive.
    public enum Reason: Equatable, Sendable {
        case skipped, refused, cannotReplace, unsupported
        case failed(FileOperationError)
    }

    /// One item in the closing overview.
    public struct Problem: Equatable, Sendable {
        public let source: URL
        public let reason: Reason
    }

    /// The outcome of an operation.
    public struct Summary: Sendable {
        public var placed: [URL] = []
        public var problems: [Problem] = []
        public var cancelled = false
    }

    /// Asks the user what to do about a conflict.
    public typealias Resolver = @Sendable (Conflict) async -> Answer

    let clone: Bool
    let planner: TransferPlanner
    let trasher: FileOperations.Trasher
    let hasTrash: @Sendable (URL) -> Bool
    let progress: @Sendable (Progress) -> Void

    public init(
        clone: Bool = true,
        planner: TransferPlanner = TransferPlanner(),
        trasher: @escaping FileOperations.Trasher = FileOperations.systemTrash,
        hasTrash: @escaping @Sendable (URL) -> Bool = CopyEngine.systemHasTrash,
        progress: @escaping @Sendable (Progress) -> Void = { _ in }
    ) {
        self.clone = clone
        self.planner = planner
        self.trasher = trasher
        self.hasTrash = hasTrash
        self.progress = progress
    }

    /// Whether the volume of `url` has a trash.
    public static let systemHasTrash: @Sendable (URL) -> Bool = { _ in true }

    /// Transfers the sources into `destination`; cancel by cancelling the calling task.
    @concurrent public func run(_ sources: [URL], into destination: URL, request: TransferPlanner.Request, resolve: Resolver) async -> Summary {
        Summary()
    }
}
