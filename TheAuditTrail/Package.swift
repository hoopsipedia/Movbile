// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "TheAuditTrail",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "TheAuditTrail", targets: ["TheAuditTrail"]),
    ],
    dependencies: [
        .package(url: "https://github.com/supabase-community/supabase-swift.git", from: "2.0.0"),
    ],
    targets: [
        .target(
            name: "TheAuditTrail",
            dependencies: [
                .product(name: "Supabase", package: "supabase-swift"),
            ],
            path: "Sources"
        ),
        .testTarget(
            name: "TheAuditTrailTests",
            dependencies: ["TheAuditTrail"],
            path: "Tests"
        ),
    ]
)
