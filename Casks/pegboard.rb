cask "pegboard" do
  version "1.3.0"
  sha256 "b12ffd909536a934b47b2f759d067555ead0b523fe72e1a691ed78654231cbe6"

  url "https://github.com/oguzcicekdal/pegboard/releases/download/v#{version}/Pegboard-#{version}.dmg"
  name "Pegboard"
  desc "Clipboard history app"
  homepage "https://github.com/oguzcicekdal/pegboard"

  depends_on macos: :ventura

  app "Pegboard.app"

  uninstall quit: "local.pegboard.clipboard"

  zap trash: [
    "~/Library/Application Support/Pegboard",
    "~/Library/Preferences/local.pegboard.clipboard.plist",
  ]

  caveats <<~EOS
    Pegboard is not notarized by Apple, so macOS blocks it the first time.
    Open it once, then go to System Settings > Privacy & Security and click Open Anyway.
  EOS
end
