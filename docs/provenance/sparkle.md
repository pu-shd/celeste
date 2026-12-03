# Sparkle for macOS updates

Celeste embeds the official Sparkle 2.10.1 framework. The release lock pins the
archive SHA-256 and the matching source commit. The release license bundle
contains Sparkle's original MIT, BSD-2-Clause, and Zlib notices. The
corresponding-source archive includes the Sparkle source snapshot.

Sparkle runs in Celeste on macOS 12 and later. Users can turn on automatic
checks in **Celeste → Settings**. The GitHub Pages appcasts follow published
releases with Apple Silicon disk images. The RC feed includes candidate and
stable releases. The stable feed includes stable releases.

Sparkle displays the published GitHub release body as Markdown in the update
window when the release has notes. The appcast keeps the GitHub release link
available. [Sparkle’s publishing documentation](https://sparkle-project.org/documentation/publishing/#embedded-release-notes)

Celeste `1.0.0-rc.13` is the first build with the Sparkle public key. Install
that build by dragging its app into Applications. Later signed releases offer
**Install Update**. Earlier builds continue to offer **Learn More**. The
**Automatically download updates** setting saves a verified DMG to Downloads.

Release verification signs the final notarized DMG with Sparkle. Once the
release evidence merges, Pages publishes the signature after matching the
DMG name, URL, size, and SHA-256 to the published GitHub asset. A release
without matching signature evidence is announced with a link to its notes.
[Signing setup](../signing.md#sparkle-update-signing)

[Sparkle 2.10.1 release](https://github.com/sparkle-project/Sparkle/releases/tag/2.10.1) · [Original license](https://github.com/sparkle-project/Sparkle/blob/ab7d71291238df6e0492143b120c9b696a35f603/LICENSE)
