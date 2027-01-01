import Foundation
let target = URL(fileURLWithPath: CommandLine.arguments[1]).standardizedFileURL
let alias = URL(fileURLWithPath: CommandLine.arguments[2]).standardizedFileURL
let data = try target.bookmarkData(options: [.suitableForBookmarkFile], includingResourceValuesForKeys: nil, relativeTo: nil)
try URL.writeBookmarkData(data, to: alias)
print("Created alias: \(alias.path)")
