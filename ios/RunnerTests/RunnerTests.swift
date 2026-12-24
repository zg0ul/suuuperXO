import StoreKitTest
import XCTest

@testable import Runner

/// Ownership against Xcode's local App Store. No network, account or money.
/// Run: xcodebuild test -workspace ios/Runner.xcworkspace -scheme dev -destination "id=<iPhone>"
/// The test purchases need iOS 17; the app itself supports iOS 15.
@available(iOS 17.0, *)
class OwnedProductsTests: XCTestCase {
  private let removeAds = "com.zg0ul.suuuperxo.remove_ads"
  private let supporterPack = "com.zg0ul.suuuperxo.supporter_pack"
  private var session: SKTestSession!

  override func setUpWithError() throws {
    #if targetEnvironment(simulator)
      // Xcode 27.3 with an iOS 26.4 simulator: storekitd says the app "is not installed for development" and refuses.
      throw XCTSkip("Run on an iPhone: the simulator refuses StoreKit test sessions.")
    #endif
    let products = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Products.storekit")
    session = try SKTestSession(contentsOf: products)
    session.resetToDefaultState()
    session.disableDialogs = true
    session.clearTransactions()
  }

  override func tearDown() {
    session?.clearTransactions()
  }

  /// StoreKit applies a test transaction a moment after it is made.
  private func expectOwned(_ expected: Set<String>, line: UInt = #line) async throws {
    var owned: Set<String> = []
    for _ in 0..<50 {
      owned = Set(await AppDelegate.ownedProducts())
      if owned == expected { return }
      try await Task.sleep(nanoseconds: 100_000_000)
    }
    XCTFail("owned \(owned), expected \(expected)", line: line)
  }

  func testOwnsNothingUntilBoughtThenEachPurchase() async throws {
    try await expectOwned([])
    try await session.buyProduct(identifier: removeAds)
    try await expectOwned([removeAds])
    try await session.buyProduct(identifier: supporterPack)
    try await expectOwned([removeAds, supporterPack])
  }

  func testRefundTakesTheProductAway() async throws {
    let transaction = try await session.buyProduct(identifier: supporterPack)
    try await expectOwned([supporterPack])
    try session.refundTransaction(identifier: UInt(transaction.id))
    try await expectOwned([])
  }

  func testAskToBuyOwnsNothingUntilApproved() async throws {
    session.askToBuyEnabled = true
    _ = try? await session.buyProduct(identifier: removeAds)
    try await expectOwned([])
    let waiting = try XCTUnwrap(session.allTransactions().first { $0.pendingAskToBuyConfirmation })
    try session.approveAskToBuyTransaction(identifier: waiting.identifier)
    try await expectOwned([removeAds])
  }
}
