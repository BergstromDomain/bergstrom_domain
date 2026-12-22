# Persona portrait prompts

The test personas' portraits (`Test_User_*.png` here), to be shown on the live site and in every
screenshot taken for the documentation. The prompts were written in Claude on the web and the images
generated in ChatGPT. The cropped portraits the User Guide uses are in
`docs/user-guide/story/images/*_portrait.png` and `docs/user-guide/system_admin/images/`.

## The request
Create ChatGPT prompts to generate images for the test users.
* Keep the same style and size for consistency, but make each image unique.
* Male: Gary, Uno, Charlie, Curtis, Adam, Dan.
* Female: Pat (Patricia), Sue, Ulrika, Chris (Christine), Sam (Samantha), Rita.
* Rita Root and Dan Daemon were added on 2026-12-23 as two more System Admins (for cases that need
  more than one).
* The images are used in the test environment, and the personas appear in every screenshot captured
  for documentation, so they're seen often.

## Common direction
Every prompt is this style block, with the persona's background colour, followed by the persona's
`Subject:` line:

> Flat vector illustration avatar, head and shoulders, centred, slight three-quarter turn, clean
> minimal style with soft shading and a limited palette. Solid flat background colour **{BACKGROUND}**,
> no gradient, no text, no logos, no border. Square 1024x1024, subject fills about 70% of the frame
> with even margins so it crops cleanly to a circle.

**Background by role**, so the personas can be told apart at a glance in screenshots:

| Role / status | Background |
|---|---|
| Guest | Light grey `#D9DDE3` |
| Pending | Amber `#F6D58E` |
| Suspended | Muted rose `#E8B4B4` |
| app_user | Sky blue `#A9CBEA` |
| content_creator | Mint green `#A8DDBF` |
| admin | Lavender `#C9B6E4` |
| system_admin | Teal `#8FC9C7` |

**For consistency in ChatGPT:**
* Generate all ten in the same chat. After the first one you like, upload or reference it and add:
  "Match the exact art style, framing and proportions of the previous image."
* No names or text in the images, so they survive renames and nothing gets garbled.
* Square 1024×1024 crops cleanly to a circle for round avatars.

## Gary Guest
Background `#D9DDE3`.
Subject: a man in his late 50s with grey stubble and a tweed flat cap, wearing a tan trench coat with
the collar up, curious friendly expression like a visitor peeking in.

## Pat Pending
Background `#F6D58E`.
Subject: a woman in her early 30s with auburn hair in a high ponytail and small gold hoop earrings,
wearing a denim jacket over a white tee, expectant hopeful half-smile.

## Sue Suspended
Background `#E8B4B4`.
Subject: a woman in her mid 40s with a sleek short black bob and round tortoiseshell glasses, wearing
a charcoal blazer, one eyebrow slightly raised in a mildly unimpressed expression.

## Uno User
Background `#A9CBEA`.
Subject: a man in his mid 20s with dark curly hair and light freckles, wearing a grey hoodie and white
wireless earbuds, relaxed easy-going smile.

## Ulrika User
Background `#A9CBEA`.
Subject: a woman in her late 20s with a long platinum-blonde side braid, wearing a chunky cream knit
sweater, warm friendly smile.

## Charlie Content Creator
Background `#A8DDBF`.
Subject: a man in his early 30s with a full red-brown beard and a rust-coloured beanie, wearing a
flannel shirt with a camera strap over one shoulder, enthusiastic grin.

## Chris Content Creator
Background `#A8DDBF`.
Subject: a woman in her mid 30s with brown skin and voluminous natural curly hair, a pencil tucked
behind one ear, wearing a mustard-yellow cardigan, thoughtful creative smile.

## Curtis Content Creator
Background `#A8DDBF`.
Subject: a man in his mid 40s with a clean-shaven head and thick black-rimmed glasses, over-ear
headphones around his neck, wearing an olive bomber jacket, calm confident expression.

## Adam Admin
Background `#C9B6E4`.
Subject: a man in his early 50s with neat salt-and-pepper side-parted hair, wearing a navy suit jacket
and open-collar light blue shirt with a plain lanyard, composed authoritative smile.

## Sam SysAdmin
Background `#8FC9C7`.
Subject: a woman in her mid 30s with a short dark undercut with purple-dyed tips, wearing a black
t-shirt and a slim headset microphone, a keycard on a lanyard, focused knowing half-smile.

## Rita Root
Background `#8FC9C7`.
Subject: a woman in her early 60s with a cropped silver pixie cut and reading glasses pushed up on her
head, wearing a faded black crew-neck t-shirt under an unbuttoned worn denim overshirt, a single small
keyboard-key pendant on a thin chain, a dry, amused, seen-it-all smirk, like someone who has fixed
every outage twice.

## Dan Daemon
Background `#8FC9C7`.
Subject: a man in his late 30s with tidy black hair tied in a short low bun and light stubble, wearing
a dark grey quarter-zip fleece over a plain collared shirt, a small round enamel pin on the collar,
calm unhurried closed-mouth smile and relaxed half-lidded eyes, like someone quietly keeping things
running in the background.

