// swift-tools-version: 5.9
import PackageDescription

let package = Package(
  name: "raw_gnss",
  platforms: [.iOS("13.0")],
  products: [
    .library(name: "raw-gnss", targets: ["raw_gnss"])
  ],
  dependencies: [],
  targets: [
    .target(name: "raw_gnss")
  ]
)
