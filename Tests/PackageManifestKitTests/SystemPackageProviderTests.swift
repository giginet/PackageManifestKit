import Foundation
import Testing

@testable import PackageManifestKit

@Suite
struct SystemPackageProviderTests {
    private let jsonDecoder = JSONDecoder()
    private let jsonEncoder = JSONEncoder()

    @Test
    func decodeSystemLibraryPackageManifest() throws {
        // .systemLibrary(
        //     name: "CSystemLibrary",
        //     providers: [.brew(["libfoo", "libbar"]), .apt(["libfoo-dev"]), .yum(["libfoo-devel"])]
        // )
        let jsonData = try #require(FixtureLoader.load(named: "system_library_package.json"))

        let manifest = try jsonDecoder.decode(Manifest.self, from: jsonData)

        let target = try #require(manifest.targets.first)
        #expect(target.name == "CSystemLibrary")
        #expect(target.type == .system)
        #expect(
            target.providers == [
                .brew(["libfoo", "libbar"]),
                .apt(["libfoo-dev"]),
                .yum(["libfoo-devel"]),
            ]
        )
    }

    @Test(
        arguments: [
            (#"{"brew":[["libfoo","libbar"]]}"#, SystemPackageProvider.brew(["libfoo", "libbar"])),
            (#"{"apt":[["libsqlite3-dev"]]}"#, .apt(["libsqlite3-dev"])),
            (#"{"yum":[["libfoo-devel"]]}"#, .yum(["libfoo-devel"])),
            (#"{"nuget":[["Foo.Bar"]]}"#, .nuget(["Foo.Bar"])),
            (#"{"apt":[[]]}"#, .apt([])),
        ]
    )
    func decodeSwiftPMShape(rawJSONString: String, expected: SystemPackageProvider) throws {
        // `swift package dump-package` emits each provider as `{"<name>": [[<packages>]]}`.
        let provider = try jsonDecoder.decode(
            SystemPackageProvider.self,
            from: Data(rawJSONString.utf8)
        )

        #expect(provider == expected)
    }

    @Test(
        arguments: [
            (#"{"brew":{"_0":["libfoo"]}}"#, SystemPackageProvider.brew(["libfoo"])),
            (#"{"apt":{"_0":["libfoo-dev"]}}"#, .apt(["libfoo-dev"])),
            (#"{"yum":{"_0":["libfoo-devel"]}}"#, .yum(["libfoo-devel"])),
            (#"{"nuget":{"_0":["Foo.Bar"]}}"#, .nuget(["Foo.Bar"])),
        ]
    )
    func decodeLegacySynthesizedShape(
        rawJSONString: String,
        expected: SystemPackageProvider
    ) throws {
        // The shape produced by the previously synthesized `Codable` conformance.
        let provider = try jsonDecoder.decode(
            SystemPackageProvider.self,
            from: Data(rawJSONString.utf8)
        )

        #expect(provider == expected)
    }

    @Test
    func encodeKeepsSynthesizedShape() throws {
        // Encoding is intentionally unchanged: only decoding learned the `dump-package` shape.
        let data = try jsonEncoder.encode(SystemPackageProvider.apt(["libsqlite3-dev"]))
        let json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let nested = try #require(json["apt"] as? [String: Any])

        #expect(json.keys.sorted() == ["apt"])
        #expect(nested["_0"] as? [String] == ["libsqlite3-dev"])
    }

    @Test(
        arguments: [
            SystemPackageProvider.brew(["libfoo", "libbar"]),
            .apt(["libfoo-dev"]),
            .yum([]),
            .nuget(["Foo.Bar"]),
        ]
    )
    func roundTrip(provider: SystemPackageProvider) throws {
        let data = try jsonEncoder.encode(provider)
        let decodedProvider = try jsonDecoder.decode(SystemPackageProvider.self, from: data)

        #expect(decodedProvider == provider)
    }

    @Test(
        arguments: [
            #"{}"#,
            #"{"pkg":[["libfoo"]]}"#,
            #"{"apt":[]}"#,
            #"{"apt":"libfoo"}"#,
        ]
    )
    func decodeInvalidShapeThrows(rawJSONString: String) {
        #expect(throws: DecodingError.self) {
            try jsonDecoder.decode(SystemPackageProvider.self, from: Data(rawJSONString.utf8))
        }
    }
}
