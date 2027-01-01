cask "pegboard" do
  version "1.2.0"
  sha256 "aa2f4f2d2b4130fa9554e38e42b666297a3ccc73cabd45acd549329c6aa3745b"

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
