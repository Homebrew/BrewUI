// Rewrites String Catalogs exactly as Xcode writes them, so a catalog edited by hand or by another
// tool does not churn on the next Xcode save. Called by scripts/localize; see `format` and `verify`.
//
//   xcrun swift scripts/localize-format.swift [--check] <catalog>...

import Foundation

/// The catalog format version the Xcode in .xcode-version writes. Update it with that file.
let formatVersion = "1.3"

var arguments = Array(CommandLine.arguments.dropFirst())
let check = arguments.first == "--check"
if check {
    arguments.removeFirst()
}

var unformatted: [String] = []
for path in arguments {
    let url = URL(fileURLWithPath: path)
    do {
        let data = try Data(contentsOf: url)
        guard var catalog = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            FileHandle.standardError.write(Data("error: \(path) is not a JSON object\n".utf8))
            exit(1)
        }
        // Rewriting a newer catalog as an older version could drop what that version added.
        if let version = catalog["version"] as? String,
           version.compare(formatVersion, options: .numeric) == .orderedDescending
        {
            let message = "error: \(path) uses catalog format \(version), newer than \(formatVersion); "
                + "update .xcode-version and formatVersion in scripts/localize-format.swift\n"
            FileHandle.standardError.write(Data(message.utf8))
            exit(1)
        }
        catalog["version"] = formatVersion
        // Xcode's own options: two-space indent, " : " separators, sorted keys, unescaped slashes and
        // no trailing newline.
        let formatted = try JSONSerialization.data(
            withJSONObject: catalog,
            options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes],
        )
        guard formatted != data else {
            continue
        }
        if check {
            unformatted.append(path)
        } else {
            try formatted.write(to: url, options: .atomic)
        }
    } catch {
        FileHandle.standardError.write(Data("error: \(path): \(error)\n".utf8))
        exit(1)
    }
}

for path in unformatted {
    FileHandle.standardError.write(Data(
        "error: \(path) is not in the form Xcode writes; run scripts/localize format and commit the result\n".utf8,
    ))
}

exit(unformatted.isEmpty ? 0 : 1)
