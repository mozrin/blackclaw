# Blackclaw agent instructions

## Public GitHub wiki

Blackclaw is a public repository. The owner has exempted its existing GitHub
wiki from the shared owner-plan and repeated initialization-confirmation
requirements. Maintain its documentation through the separate `wiki/` Git
checkout after verifying that its remote belongs to Blackclaw. Preserve wiki
history and publish authorized documentation updates with a normal push.

## Census browser languages

Plan, populate and enable the core 20 languages in the Godot app on every
release. The core set is English, Thai, Vietnamese, Indonesian, Malay,
Filipino, Burmese, Khmer, Lao, Simplified Chinese, Japanese, Korean, Hindi,
Bengali, Arabic, Spanish, Brazilian Portuguese, French, German and Russian.
English is the fallback. Arabic requires right-to-left layout. Check all
enabled catalogs before export and localize new controls, accessibility labels,
help and status messages when introducing them.

The globe menu also offers Klingon, Vulcan and Elvish (Quenya). Keep all
app-owned interface strings and the in-app credits available in each of
the 23 enabled catalogs. Game data and exact Census keys stay in the
source data language.

## App preview

When the owner is testing through the temporary Cloudflare preview, keep the
same tunnel and publish each ready app build to its existing origin. Verify
the requested behavior through that exact public URL before reporting it ready
or complete.
