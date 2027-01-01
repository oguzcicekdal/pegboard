cask "pegboard" do
  version "1.1.0"
  sha256 "8972d9b20e166fe1df6b569bf625f82e475a4dd523f25ae9a5d3775993033680"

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
