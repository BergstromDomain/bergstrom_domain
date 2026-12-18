# TASK
* Generate an image for [PURPOSE — e.g. "Cookbook app landing page hero image"].

---

# KIND
* Kind: [Landing page | Persona portrait | Placeholder | Other]
* Category (landing pages and app images): [Personal | Professional], from the app's plan
  (`<Name>_App.md`, **Category:** line). It decides the STYLE below.
* Source file and prompt: save the generated image **and this prompt** in `docs/design/`:
  `landing-pages/<Brand>_Landingpage_Wide.png` with its section in `App_Landing_Page_Prompts.md`, or
  `personas/Test_User_<Name>.png` with its section in `Persona_Portrait_Prompts.md`.

---

# PLACEMENT
* Where it's used: [landing page hero | app thumbnail (home page) | item placeholder
  (no user-uploaded image) | avatar placeholder | other]
* Dimensions / aspect ratio: [e.g. 1200x600, or "square, matches existing app thumbnails"].
  For an app landing-page hero specifically: ~2.5:1 (e.g. 1983×793, as used by Occasions
  and Chronicle) — matches the `app_landing` partial's full-width/`clamp(16rem, 45vh,
  28rem)`-tall hero container closely enough that `object-fit: cover` crops very little.
  A 16:9 image crops noticeably more at typical desktop widths — confirmed the hard way
  once already, don't repeat it.
* Responsive behaviour: [does it need to crop/scale gracefully, any art-direction concerns]

---

# STYLE
* Match the app's category (the two themes in `app/assets/stylesheets/application.css`; mockups in
  `docs/design/personal-professional/Personal_Professional_Mockups.html`). Flag it if the image
  deliberately departs from its category's style.
  * **Personal** (light, "Daylight and dusk blue"): clean, modern editorial vector illustration on a
    warm neutral/off-white background, several muted complementary colours, rounded forms, soft
    shadows, generous negative space. It sits on a light page (#f7f8fa) next to dusk blue
    (#3a5a8c). Follow the "Common visual direction" in `App_Landing_Page_Prompts.md`.
  * **Professional** (dark, "Graphite and teal"): softly lit digital illustration on dark graphite
    (#111418), a subtle low teal glow behind the centre, translucent frosted-glass shapes, a thin
    teal (#3fb8af) accent line, restrained colour (graphite, teal and soft white only). Quiet,
    focused and premium; no bright neon, no busy background. It sits on a dark page, so a light
    background looks pasted in. Model: the Dossier section of `App_Landing_Page_Prompts.md`.
* Reference images: [existing app images to match tone/style against, if any]
* Subject matter: [what should actually be depicted]
* Things to avoid: [text baked into the image, faces if it's a generic placeholder, etc.]

---

# DESTINATION
* File path: [e.g. `public/[name].jpg` or `app/assets/images/[app]/[name].png`]
* Naming convention: [match existing pattern — check `public/` for precedent before inventing
  a new one]

---

# RIGHTS / PROVENANCE
* Generation tool/source: [...]
* Any usage restriction to note (e.g. generated-image ToS, stock license): [...]

---

# OPEN QUESTIONS
*(Running log of unresolved questions raised while sourcing/generating the image.)*
*
