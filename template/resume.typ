// Resume template. Renders a resume YAML file (see data/resume.zh.yaml) to PDF.
//
// Usually invoked through scripts/build.py, which passes:
//   --input data=<root-relative path to the YAML file>   e.g. /data/resume.zh.yaml
//   --input density=<0..6>                               0 = roomy, 6 = tightest
//
// Text fields in the YAML are evaluated as Typst markup, so they may use
// *bold*, #link("url")[text], and the helpers in `markup-scope` below
// (#n[...] highlights a quantified result, #gh("owner/repo#123") links a PR/issue).

#let data-path = sys.inputs.at("data", default: "/data/resume.zh.yaml")
#let density = int(sys.inputs.at("density", default: "0"))
#let cv = yaml(data-path)
#let data-dir = data-path.split("/").slice(0, -1).join("/")

#let meta = cv.at("meta", default: (:))
#let lang = meta.at("lang", default: "zh")
#let layout = cv.at("layout", default: (:))

// ------------------------------------------------------------------ theme
// A single theme for now; multi-theme support is tracked in TODO.md.
#let theme = (
  accent: rgb("#1d4e89"),
  accent-soft: rgb("#e8eef6"),
  ink: rgb("#1f2328"),
  muted: rgb("#5b6470"),
  rule: rgb("#c9d3df"),
)

// Density presets: font size, paragraph leading, vertical spacing scale.
#let presets = (
  (size: 10pt, leading: 0.66em, gap: 1.0),
  (size: 9.85pt, leading: 0.64em, gap: 0.95),
  (size: 9.7pt, leading: 0.62em, gap: 0.9),
  (size: 9.55pt, leading: 0.6em, gap: 0.85),
  (size: 9.4pt, leading: 0.57em, gap: 0.76),
  (size: 9.2pt, leading: 0.54em, gap: 0.68),
  (size: 9pt, leading: 0.52em, gap: 0.6),
)
#let P = presets.at(calc.clamp(density, 0, presets.len() - 1))
#let sp(x) = x * P.gap

// ------------------------------------------------------------------ i18n
#let L = (
  zh: (
    present: "至今",
    yr: " 年", mo: " 个月", dur-sep: " ",
    updated: "更新于",
    sections: (
      highlights: "核心数据",
      summary: "个人简介",
      experience: "工作经历",
      skills: "专业技能",
      education: "教育经历",
      projects: "个人项目",
      awards: "荣誉奖项",
    ),
  ),
  en: (
    present: "Present",
    yr: " yr", mo: " mos", dur-sep: " ",
    updated: "Updated",
    sections: (
      highlights: "Highlights",
      summary: "Summary",
      experience: "Experience",
      skills: "Skills",
      education: "Education",
      projects: "Projects",
      awards: "Awards",
    ),
  ),
).at(lang)

// ------------------------------------------------------------------ icons
// Font Awesome Free 7 code points (fonts are installed by scripts/setup.sh).
#let fa-solid = (
  phone: "\u{f095}", email: "\u{f0e0}", web: "\u{f0ac}", blog: "\u{f781}",
  location: "\u{f3c5}", birthday: "\u{f1fd}", degree: "\u{f19d}", user: "\u{f007}",
  briefcase: "\u{f0b1}", code: "\u{f121}", gears: "\u{f085}", chart: "\u{f201}",
  award: "\u{f559}", link: "\u{f0c1}", star: "\u{f005}",
)
#let fa-brands = (github: "\u{f09b}", linkedin: "\u{f08c}", zhihu: "\u{f63f}")

#let icon(name, fill: theme.accent) = {
  if name in fa-brands {
    text(font: "Font Awesome 7 Brands", fill: fill, fa-brands.at(name))
  } else if name in fa-solid {
    text(font: "Font Awesome 7 Free", weight: 900, fill: fill, fa-solid.at(name))
  }
}

#let section-icons = (
  highlights: "chart", summary: "user", experience: "briefcase",
  skills: "gears", education: "degree", projects: "code", awards: "award",
)

// ------------------------------------------------------------------ markup helpers
#let n(body) = text(fill: theme.accent, weight: "bold", body)
#let gh(ref) = {
  // "owner/repo#123" -> linked "#123"; "owner/repo" -> linked repo name.
  let parts = ref.split("#")
  let url = "https://github.com/" + parts.at(0) + if parts.len() > 1 { "/pull/" + parts.at(1) } else { "" }
  link(url, text(fill: theme.accent, if parts.len() > 1 { "#" + parts.at(1) } else { parts.at(0) }))
}
#let tag(body) = box(
  fill: theme.accent-soft, inset: (x: 3pt, y: 1.5pt), outset: (y: 0.5pt), radius: 2pt,
  text(size: 0.82em, weight: "bold", fill: theme.accent, body),
)
#let markup-scope = (n: n, gh: gh, tag: tag)
#let md(s) = if s == none { none } else if type(s) == str { eval(s, mode: "markup", scope: markup-scope) } else { s }

#let visible(items) = items.filter(x => type(x) != dictionary or not x.at("hidden", default: false))

// ------------------------------------------------------------------ dates
#let fmt-date(d) = if d == "present" { L.present } else { str(d) }
#let to-months(d) = {
  let p = str(d).split(".")
  int(p.at(0)) * 12 + int(p.at(1)) - 1
}
#let duration(start, end) = {
  let today = str(meta.at("updated", default: "2026.12")).replace("-", ".").split(".").slice(0, 2).join(".")
  let m = to-months(if end == "present" { today } else { end }) - to-months(start)
  if m <= 0 { return none }
  let y = calc.quo(m, 12)
  let r = calc.rem(m, 12)
  let parts = ()
  if y > 0 { parts.push(str(y) + L.yr) }
  if r > 0 { parts.push(str(r) + L.mo) }
  parts.join(L.dur-sep)
}
#let date-range(start, end) = fmt-date(start) + " – " + fmt-date(end)

// ------------------------------------------------------------------ page setup
#set document(title: cv.basics.name + " - Resume", author: cv.basics.name)
#set page(
  paper: "a4",
  margin: (x: 1.45cm, top: 1.15cm, bottom: 1.25cm),
  footer: context {
    set text(size: 7.5pt, fill: theme.muted)
    grid(
      columns: (1fr, 1fr),
      align(left, if meta.at("updated", default: none) != none [#L.updated #meta.updated]),
      align(right)[#counter(page).display() / #counter(page).final().first()],
    )
  },
)
#set text(
  font: ("Noto Sans SC",),
  size: P.size,
  fill: theme.ink,
  lang: lang,
  region: if lang == "zh" { "cn" } else { "us" },
)
#set par(leading: P.leading, spacing: sp(0.7em), justify: true)
#set list(indent: 0.2em, body-indent: 0.45em, spacing: P.leading, marker: text(fill: theme.accent, size: 0.9em, [•]))
#show link: set text(fill: theme.accent)
#show strong: set text(weight: "bold")

// ------------------------------------------------------------------ building blocks
// A left-aligned title with right-aligned meta (dates), sharing one baseline.
#let title-row(title, meta) = grid(
  columns: (1fr, auto), column-gutter: 1em, align: (left + bottom, right + bottom),
  title, meta,
)

#let section(key, title: none) = {
  v(sp(0.75em))
  block(sticky: true, below: sp(0.55em), {
    set text(size: 1.18em, weight: "bold", fill: theme.accent)
    box(icon(section-icons.at(key, default: "star")))
    h(0.45em)
    if title != none { title } else { L.sections.at(key, default: key) }
    h(0.6em)
    box(width: 1fr, baseline: -0.3em, line(length: 100%, stroke: 0.7pt + theme.rule))
  })
}

#let header() = {
  let b = cv.basics
  let contact(c) = {
    let body = if "url" in c { link(c.url, text(fill: theme.ink, c.text)) } else { c.text }
    box[#icon(c.icon) #h(0.2em) #body]
  }
  let photo = b.at("photo", default: none)
  grid(
    columns: if photo != none { (1fr, auto) } else { (1fr,) },
    column-gutter: 1em,
    align: (left + horizon, right + horizon),
    {
      text(size: 2.15em, weight: "bold", tracking: if lang == "zh" { 0.12em } else { 0pt }, b.name)
      if "name_alt" in b { h(0.6em); text(size: 1.15em, fill: theme.muted, b.name_alt) }
      v(sp(0.35em), weak: true)
      if "headline" in b { text(size: 1.12em, weight: "medium", fill: theme.accent, md(b.headline)) }
      v(sp(0.55em), weak: true)
      set text(size: 0.92em)
      for row in b.at("contact_rows", default: ()) {
        block(above: sp(0.45em), below: 0pt, row.map(contact).join(h(1.1em)))
      }
    },
    if photo != none {
      box(clip: true, radius: 3pt, stroke: 0.6pt + theme.rule,
        image(data-dir + "/" + photo, width: 2.45cm, height: 2.45cm * 1.25, fit: "cover"))
    },
  )
}

#let highlights(items) = context {
  let items = visible(items)
  let card-body(it) = align(center, {
    // Short numbers get the big size; role names ("Core Contributor") a smaller one.
    let big = it.value.clusters().len() <= 6
    text(size: if big { 1.45em } else { 1.1em }, weight: "bold", fill: theme.accent, md(it.value))
    v(sp(0.25em), weak: true)
    text(size: 0.82em, fill: theme.muted, md(it.label))
  })
  // Give each card a width proportional to its content so long role names don't wrap.
  let widths = items.map(it => measure(card-body(it)).width / 1pt + 14)
  let pad-y = sp(0.5em) + 0.15em
  let height = calc.max(..items.map(it => measure(card-body(it)).height)) + 2 * pad-y.to-absolute()
  grid(
    columns: widths.map(w => w * 1fr),
    column-gutter: 0.5em,
    ..items.map(it => block(
      width: 100%, height: height, fill: theme.accent-soft, radius: 3pt, inset: (x: 0.4em, y: pad-y),
      align(horizon, card-body(it)),
    ))
  )
}

// A plain string renders as a paragraph, a list as bullets.
#let summary(s) = if type(s) == str { par(md(s)) } else { list(..visible(s).map(md)) }

#let bullet(it) = {
  if type(it) == str { return [- #md(it)] }
  let head = if "tag" in it { tag(it.tag) + h(0.35em) } else { none }
  let details = visible(it.at("details", default: ()))
  [- #head#md(it.text)
    #if details.len() > 0 {
      set list(marker: text(fill: theme.muted, size: 0.8em, [◦]))
      list(..details.map(md))
    }
  ]
}

#let project(p) = {
  block(above: sp(0.75em), below: sp(0.4em), sticky: true, {
    title-row(
      {
        text(weight: "bold", fill: theme.accent, md(p.name))
        if "links" in p { h(0.5em); text(size: 0.9em, p.links.map(md).join(h(0.5em))) }
      },
      if "start" in p { text(size: 0.9em, fill: theme.muted, date-range(p.start, p.end)) },
    )
  })
  if "background" in p {
    block(above: 0pt, below: sp(0.4em), sticky: true, text(size: 0.95em, fill: theme.muted, md(p.background)))
  }
  visible(p.at("items", default: ())).map(bullet).join()
}

#let experience(e) = {
  block(above: sp(1.15em), below: sp(0.35em), sticky: true, title-row(
    {
      text(size: 1.08em, weight: "bold", md(e.org))
      if "team" in e { text(fill: theme.muted)[ · ]; text(weight: "medium", md(e.team)) }
      if "role" in e { text(fill: theme.muted)[ · ]; text(weight: "medium", md(e.role)) }
    },
    text(size: 0.92em, fill: theme.muted, {
      date-range(e.start, e.end)
      let d = duration(e.start, e.end)
      if d != none { if lang == "zh" [（#d）] else [ (#d)] }
    }),
  ))
  if "summary" in e { block(above: 0pt, below: sp(0.35em), sticky: true, text(size: 0.95em, style: "italic", fill: theme.muted, md(e.summary))) }
  visible(e.at("items", default: ())).map(bullet).join()
  for p in visible(e.at("projects", default: ())) { project(p) }
}

#let skills(items) = {
  let items = visible(items)
  grid(
    columns: (auto, 1fr),
    column-gutter: 0.8em,
    row-gutter: sp(0.55em),
    ..items.map(s => (text(weight: "bold", fill: theme.accent, md(s.label)), md(s.text))).flatten()
  )
}

#let education(items) = {
  for ed in visible(items) {
    block(above: sp(0.45em), below: sp(0.45em), {
      title-row(
        {
          text(weight: "bold", md(ed.school))
          for k in ("college", "major", "degree") {
            if k in ed { text(fill: theme.muted)[ · ]; md(ed.at(k)) }
          }
        },
        text(size: 0.92em, fill: theme.muted, date-range(ed.start, ed.end)),
      )
      if "note" in ed { text(size: 0.92em, fill: theme.muted, md(ed.note)) }
    })
  }
}

#let projects(items) = {
  for pr in visible(items) {
    [- #text(weight: "bold", if "url" in pr { link(pr.url, text(fill: theme.accent, md(pr.name))) } else { md(pr.name) })#if "stats" in pr { h(0.4em); text(size: 0.9em, fill: theme.muted, md(pr.stats)) }#if lang == "zh" [：] else [: ]#md(pr.text)]
  }
}

#let awards(items) = list(..visible(items).map(md))

#let renderers = (
  highlights: () => highlights(cv.highlights),
  summary: () => summary(cv.summary),
  experience: () => for e in visible(cv.experience) { experience(e) },
  skills: () => skills(cv.skills),
  education: () => education(cv.education),
  projects: () => projects(cv.projects),
  awards: () => awards(cv.awards),
)

// ------------------------------------------------------------------ document
#header()
#v(sp(0.2em))

#for key in layout.at("sections", default: ("highlights", "experience", "skills", "education")) {
  if key in cv and key in renderers {
    let titles = layout.at("titles", default: (:))
    if key == "highlights" { v(sp(0.75em)) } else { section(key, title: titles.at(key, default: none)) }
    renderers.at(key)()
  }
}

// Page count and how far down the last page the content reaches; read by scripts/build.py.
#context [#metadata((
  pages: counter(page).final().first(),
  end-y: here().position().y / 1pt,
  page-height: page.height / 1pt,
)) <resume-stats>]
