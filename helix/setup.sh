#!/usr/bin/env bash
# helix/setup.sh: install pinned pure-Scheme Steel plugins into ~/.local/share/steel/cogs and
# compile xit.hx's tree-sitter grammar into ~/.config/helix/runtime. Direct GitHub commit tarballs
# avoid steel-bin's broken `forge pkg install` (missing steel/packages/packages.scm) and keep every
# plugin and transitive dependency pinned by exact commit SHA.
. "$(dirname -- "${BASH_SOURCE[0]}")/../tools/setup-lib.sh"

cogs=${XDG_DATA_HOME:-$HOME/.local/share}/steel/cogs
hx_rt=${XDG_CONFIG_HOME:-$HOME/.config}/helix/runtime
stamp=$cogs/.dotfiles-plugins.stamp

# <cog-dir> <github-owner/repo> <commit-sha>
plugins=(
	"notify         chuwy/notify.hx                0a328073e6d3e5041346374ae747c275ab8ce746"
	"devicons       ivoronin/devicons.hx           6e847c1e00850d98d69aca07e63cc81417a6959c"
	"splash-hx      mattwparas/splash.hx           cd84a6a3d7d36e9076501c27bdb909447f12d60a"
	"smooth-scroll  thomasschafer/smooth-scroll.hx 1ed8b088e465fb139389c36ad158ba4a2d9e1bbc"
	"context        sandalbanditten/context.hx     396646eb817e2a27307c8c5549e5763a498fc509"
	"who            Ra77a3l3-jar/who.hx            c0eb631b4b1b2239f5d83940b949558e4060e3c3"
	"xit            j03-dev/xit.hx                 a70ebc08912829fe9c74380b0eb3e02b6d443031"
	"grove          ivoronin/grove.hx              82b8aa936a535644bb724d1319b9a0217d21b0c4"
	"microscope     chuwy/microscope.hx            7fe4e60f0c4fb715118591c71ed0a82b111f07a8"
)

fetch_cog() {
	local name=$1 slug=$2 sha=$3 tmp
	tmp=$(mktemp -d "$cogs/.$name.XXXXXX")
	if ! retry curl -fsSL -o "$tmp/src.tar.gz" "https://github.com/$slug/archive/$sha.tar.gz" ||
		! tar -xzf "$tmp/src.tar.gz" -C "$tmp" --strip-components=1; then
		rm -rf "$tmp"
		return 1
	fi
	rm -f "$tmp/src.tar.gz"
	rm -rf "$cogs/$name"
	mv "$tmp" "$cogs/$name"
	echo "helix   plugin $name ($slug@${sha:0:7})"
}

install_plugins() {
	local entry name slug sha
	mkdir -p "$cogs" "$hx_rt/grammars" "$hx_rt/queries/xit"
	for entry in "${plugins[@]}"; do
		read -r name slug sha <<<"$entry"
		fetch_cog "$name" "$slug" "$sha"
	done
	# xit.hx provides a tiny C tree-sitter parser and highlight query for its *git* status buffer
	cp "$cogs/xit/runtime/queries/xit/highlights.scm" "$hx_rt/queries/xit/highlights.scm"
	"${CC:-cc}" -fPIC -shared -fno-exceptions -I "$cogs/xit/grammar/xit/src" \
		-o "$hx_rt/grammars/xit.so" -xc -std=c11 \
		"$cogs/xit/grammar/xit/src/parser.c" -Wl,-z,relro,-z,now
	echo "helix   grammar xit.so"
}

missing_any() {
	[[ -f $hx_rt/grammars/xit.so && -f $hx_rt/queries/xit/highlights.scm ]] || return 0
	local entry name _
	for entry in "${plugins[@]}"; do
		read -r name _ <<<"$entry"
		[[ -d $cogs/$name ]] || return 0
	done
	return 1
}

mkdir -p "$cogs"
missing_any && rm -f "$stamp"
printf '%s\n' "${plugins[@]}" | when_changed "$stamp" install_plugins
