#!/usr/bin/env sh
# `pnpm apple:phone`: put this worktree's Onda on your iPhone over Wi-Fi, with
# a Convex preview backend of its own. See apps/apple/README.md ("On your iPhone").
#
# Needs the preview deploy key in ~/.config/onda/convex-preview-deploy-key
# (Convex -> project onda -> Settings -> Preview deploy keys; mode 600), and
# the iPhone paired with this Mac (Xcode -> Devices) and on the same Wi-Fi.
# PHONE=<udid> picks one when several are paired.
set -eu

root="$(git rev-parse --show-toplevel)"
apple="$root/apps/apple"
scheme=Onda
bundle=club.onda.dev

# The phone: PHONE, else the one paired iPhone that's reachable.
phone="${PHONE:-}"
if [ -z "$phone" ]; then
	devices="$(mktemp)"
	trap 'rm -f "$devices"' EXIT
	xcrun devicectl list devices --json-output "$devices" > /dev/null
	phone="$(node -e '
		const d = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8")).result.devices
		const ok = d.filter((x) => x.hardwareProperties?.platform === "iOS"
			&& x.hardwareProperties?.reality === "physical"
			&& x.connectionProperties?.pairingState === "paired"
			&& x.connectionProperties?.tunnelState !== "unavailable")
		if (ok.length === 1) console.log(ok[0].hardwareProperties.udid)
		else console.error(ok.length ? "Several iPhones: set PHONE=<udid>" : "No paired iPhone in reach: unlock it, same Wi-Fi as this Mac")
	' "$devices")"
	[ -n "$phone" ] || exit 1
fi

key_file="$HOME/.config/onda/convex-preview-deploy-key"
[ -f "$key_file" ] || {
	echo "No preview deploy key at $key_file (see the top of this script)" >&2
	exit 1
}
key="$(cat "$key_file")"
case "$key" in
preview:*) ;;
*)
	echo "$key_file isn't a preview deploy key; refusing to deploy" >&2
	exit 1
	;;
esac

name="$(sh "$root/scripts/preview-name.sh")"
case "$name" in
"" | main | staging)
	echo "apple:phone: no preview for '$name'; work on a feature branch" >&2
	exit 1
	;;
esac

echo "Deploying this worktree's backend to its preview, ${name}…"
out="$(mktemp)"
(cd "$root/packages/backend" && CONVEX_DEPLOY_KEY="$key" npx convex deploy --preview-name "$name" \
	--cmd "printf %s \"\$CONVEX_URL\" > '$out'" --cmd-url-env-var-name CONVEX_URL)
url="$(cat "$out")"
rm -f "$out"
[ -n "$url" ] || {
	echo "apple:phone: the deploy didn't say the preview's URL" >&2
	exit 1
}
(cd "$root/packages/backend" && CONVEX_DEPLOY_KEY="$key" npx convex env --preview-name "$name" \
	set SITE_URL "https://$name.preview.onda.club" > /dev/null)
echo "Backend: $url"

(cd "$apple" && xcodegen generate --quiet)

derived="$apple/build/phone"
echo "Building ${scheme} for the iPhone…"
mkdir -p "$derived"
log="$derived/build.log"
xcodebuild build \
	-project "$apple/Onda.xcodeproj" -scheme "$scheme" -configuration Debug \
	-destination "id=$phone" -derivedDataPath "$derived" -allowProvisioningUpdates \
	ONDA_CONVEX_URL="$(printf '%s' "$url" | sed 's#//#/$()/#')" > "$log" 2>&1 || {
	grep -E "error:" "$log" | grep -v "exit code 0" | head -20 >&2
	echo "Build failed; the whole log: $log" >&2
	exit 1
}

app="$derived/Build/Products/Debug-iphoneos/$scheme.app"
xcrun devicectl device install app --device "$phone" "$app" > /dev/null
echo "Installed ${scheme} (dev) ($bundle)."
if ! xcrun devicectl device process launch --device "$phone" "$bundle" > /dev/null 2>&1; then
	echo "Couldn't open it (is the iPhone locked?): open ${scheme} (dev) on the phone."
fi
