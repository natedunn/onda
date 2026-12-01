#!/usr/bin/env sh
# `pnpm apple:testflight`: archive Onda as a Release build and upload it to
# App Store Connect (TestFlight). See apps/apple/README.md ("TestFlight").
#
#   pnpm apple:testflight                archive and upload
#   NO_UPLOAD=1 pnpm apple:testflight    archive and export only
#
# Release builds always talk to production (Config/Shared.xcconfig). The version
# comes from package.json; the build number is the UTC build time so each upload
# is strictly higher than the last.
set -eu

root="$(git rev-parse --show-toplevel)"
apple="$root/apps/apple"
scheme=Onda

command -v xcodegen > /dev/null || {
	echo "xcodegen is missing: brew install xcodegen" >&2
	exit 1
}

version="$(node -p "require('$root/package.json').version")"
build="$(date -u +%y%m%d.%H%M)"
team="$(sed -n 's/^DEVELOPMENT_TEAM = //p' "$apple/Config/Shared.xcconfig")"
out="$apple/build/testflight/$scheme-$version-$build"
mkdir -p "$out"

auth=""
if [ -n "${ASC_KEY_PATH:-}" ]; then
	auth="-authenticationKeyPath $ASC_KEY_PATH -authenticationKeyID ${ASC_KEY_ID:?} -authenticationKeyIssuerID ${ASC_ISSUER_ID:?}"
fi

(cd "$apple" && xcodegen generate --quiet)

echo "Archiving $scheme $version ($build) for production…"
# shellcheck disable=SC2086 # $auth is several arguments, or none
xcodebuild archive -quiet \
	-project "$apple/Onda.xcodeproj" -scheme "$scheme" -configuration Release \
	-destination "generic/platform=iOS" -archivePath "$out/$scheme.xcarchive" \
	-allowProvisioningUpdates $auth \
	MARKETING_VERSION="$version" CURRENT_PROJECT_VERSION="$build"

destination=upload
[ "${NO_UPLOAD:-}" = 1 ] && destination=export
cat > "$out/ExportOptions.plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>method</key><string>app-store-connect</string>
	<key>destination</key><string>$destination</string>
	<key>teamID</key><string>$team</string>
	<key>signingStyle</key><string>automatic</string>
	<key>manageAppVersionAndBuildNumber</key><false/>
	<key>uploadSymbols</key><true/>
</dict>
</plist>
EOF

echo "Exporting$([ "$destination" = upload ] && echo " and uploading")…"
# shellcheck disable=SC2086
xcodebuild -exportArchive -quiet \
	-archivePath "$out/$scheme.xcarchive" -exportPath "$out" \
	-exportOptionsPlist "$out/ExportOptions.plist" \
	-allowProvisioningUpdates $auth

if [ "$destination" = upload ]; then
	echo "Uploaded $scheme $version ($build). It shows in App Store Connect -> TestFlight once Apple finishes processing it (usually 5 to 15 minutes)."
else
	echo "Exported to $out"
fi
