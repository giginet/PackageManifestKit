import Foundation

public enum SystemPackageProvider: Hashable, Encodable, Sendable {
    case brew([String])
    case apt([String])
    case yum([String])
    case nuget([String])
}

extension SystemPackageProvider {
    private enum CodingKeys: String, CodingKey {
        case brew, apt, yum, nuget
    }

    /// Keys of the shape produced by the synthesized `Encodable` conformance.
    private enum LegacyCodingKeys: String, CodingKey {
        case _0
    }
}

extension SystemPackageProvider: Decodable {
    /// Decodes the shape emitted by `swift package dump-package` (`{"apt": [["libsqlite3-dev"]]}`).
    /// The shape produced by the previously synthesized conformance (`{"apt": {"_0": [...]}}`)
    /// is also accepted for backward compatibility.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        guard let key = container.allKeys.first else {
            throw DecodingError.dataCorrupted(
                .init(
                    codingPath: decoder.codingPath,
                    debugDescription: "No keys found for SystemPackageProvider.")
            )
        }

        let packages: [String]
        if var nested = try? container.nestedUnkeyedContainer(forKey: key) {
            packages = try nested.decode([String].self)
        } else {
            let nested = try container.nestedContainer(
                keyedBy: LegacyCodingKeys.self,
                forKey: key
            )
            packages = try nested.decode([String].self, forKey: ._0)
        }

        switch key {
        case .brew:
            self = .brew(packages)
        case .apt:
            self = .apt(packages)
        case .yum:
            self = .yum(packages)
        case .nuget:
            self = .nuget(packages)
        }
    }
}
