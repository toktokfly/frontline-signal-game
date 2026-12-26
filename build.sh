set -eu
D="Frontline Signal.app/Contents"
mkdir -p "$D/MacOS" "$D/Resources"
swiftc main.swift Room.swift -o "$D/MacOS/Signal"
cp index.html "$D/Resources/"
if test -f Signal.icns; then cp Signal.icns "$D/Resources/"; fi
cat > "$D/Info.plist" <<'PLIST'
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.capybara.frontlinesignal</string>
<key>CFBundleExecutable</key><string>Signal</string>
<key>CFBundleName</key><string>Frontline Signal</string>
<key>CFBundleIconFile</key><string>Signal</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>NSLocalNetworkUsageDescription</key><string>Host or join a two-player Frontline Signal battle on this local network.</string>
<key>NSAppTransportSecurity</key><dict><key>NSAllowsLocalNetworking</key><true/></dict>
<key>CFBundleVersion</key><string>2</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "Frontline Signal.app"
