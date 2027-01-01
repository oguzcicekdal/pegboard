cask "pegboard" do
  version "1.4.0"
  sha256 "72693f65b50366b3cc05e63927526b568a42c373726884e8de8a908b62a37bad"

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
