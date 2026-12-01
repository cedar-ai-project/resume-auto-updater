// Resume template. Renders a resume YAML file (see data/resume.zh.yaml) to PDF.
// The look follows the LaTeX `resume` class by Weitian LI
// (https://github.com/liweitianux/resume): IBM Plex Serif + Noto Serif SC, navy accents,
// ruled section titles, and a right-aligned date column separated by a vertical rule.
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
#let base = rgb("#000066")
#let theme = (
  link: base,
  accent: color.mix((base, 90%), (white, 10%)),  // name, section titles
  symbol: color.mix((base, 85%), (white, 15%)),  // icons
  emph: rgb("#000080"),                          // metrics, tags, labels, project titles
  ink: black,
  muted: gray.darken(20%),
  rule: black,
  accent-soft: color.mix((base, 8%), (white, 92%)),
)
#let mono = "IBM Plex Mono"

// Density presets: font size, paragraph leading, vertical spacing scale.
// Leading ~0.8em matches the class's 1.25 line spread for Chinese; denser presets shrink
// the font and gaps first and keep leading >= 0.72em.
#let presets = (
  (size: 10.5pt, leading: 0.86em, gap: 1.0),
  (size: 10.25pt, leading: 0.84em, gap: 0.95),
  (size: 10pt, leading: 0.82em, gap: 0.9),
  (size: 9.8pt, leading: 0.8em, gap: 0.85),
  (size: 9.6pt, leading: 0.77em, gap: 0.8),
  (size: 9.4pt, leading: 0.74em, gap: 0.75),
  (size: 9.2pt, leading: 0.72em, gap: 0.7),
)
#let P = presets.at(calc.clamp(density, 0, presets.len() - 1))
#let sp(x) = x * P.gap

// ------------------------------------------------------------------ i18n
#let L = (
  zh: (
    present: "至今",
    yr: " 年", mo: " 个月", dur-sep: " ",
    updated: "更新于",
    background: "项目背景：", work: "主要工作：", colon: "：",
    sections: (
      highlights: "核心数据",
      summary: "个人简介",
      experience: "工作经历",
      project_experience: "项目经历",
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
    background: "Background: ", work: "Contributions: ", colon: ": ",
    sections: (
      highlights: "Highlights",
      summary: "Summary",
      experience: "Experience",
      project_experience: "Projects at Work",
      skills: "Skills",
      education: "Education",
      projects: "Personal Projects",
      awards: "Awards",
    ),
  ),
).at(lang)

// ------------------------------------------------------------------ icons
// Font Awesome Free 7 code points (fonts are installed by scripts/setup.sh).
#let fa-solid = (
  phone: "\u{f095}", email: "\u{f0e0}", web: "\u{f0ac}", blog: "\u{f781}",
  location: "\u{f3c5}", birthday: "\u{f1fd}", degree: "\u{f19d}", user: "\u{f007}",
  university: "\u{f19c}", briefcase: "\u{f0b1}", code: "\u{f121}", gears: "\u{f085}",
  chart: "\u{f201}", award: "\u{f559}", link: "\u{f0c1}", star: "\u{f005}",
  angle-right: "\u{f105}", edit: "\u{f044}",
)
#let fa-brands = (github: "\u{f09b}", linkedin: "\u{f08c}", zhihu: "\u{f63f}")

#let icon(name, fill: theme.symbol) = box(width: 1em, align(center, {
  if name == "email" {
    // FA7 dropped the "at" glyph used by the class (\faAt); a bold @ looks the same.
    text(font: "IBM Plex Serif", weight: "bold", fill: fill, "@")
  } else if name in fa-brands {
    text(font: "Font Awesome 7 Brands", fill: fill, fa-brands.at(name))
  } else if name in fa-solid {
    text(font: "Font Awesome 7 Free", weight: 900, fill: fill, fa-solid.at(name))
  }
}))

#let section-icons = (
  highlights: "chart", summary: "user", experience: "briefcase", project_experience: "code",
  skills: "gears", education: "degree", projects: "star", awards: "award",
)

// ------------------------------------------------------------------ markup helpers
#let n(body) = text(fill: theme.emph, weight: "bold", body)
#let gh(ref) = {
  // "owner/repo#123" -> linked "#123"; "owner/repo" -> linked repo name.
  let parts = ref.split("#")
  let url = "https://github.com/" + parts.at(0) + if parts.len() > 1 { "/pull/" + parts.at(1) } else { "" }
  link(url, underline(text(font: mono, size: 0.95em, if parts.len() > 1 { "#" + parts.at(1) } else { parts.at(0) })))
}
#let tag(body) = text(weight: "bold", fill: theme.emph)[\[#body\]]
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

// ------------------------------------------------------------------ page setup
#set document(title: (if lang == "zh" { "简历 | " } else { "Resume | " }) + cv.basics.name, author: cv.basics.name)
#set page(
  paper: "a4",
  margin: (x: 1.5cm, top: 1.5cm, bottom: 1.3cm),
  // Like the class: file info only on the last page.
  footer: context if here().page() == counter(page).final().first() and "updated" in meta {
    set text(size: 0.8em, fill: theme.muted)
    icon("edit", fill: theme.muted)
    [#L.updated #meta.updated]
  },
)
#set text(
  // Plex covers Latin inside CJK text; Noto Serif SC renders the Chinese and CJK punctuation.
  font: ((name: "IBM Plex Serif", covers: "latin-in-cjk"), "Noto Serif SC"),
  size: P.size,
  fill: theme.ink,
  lang: lang,
  region: if lang == "zh" { "cn" } else { "us" },
)
#set par(leading: P.leading, spacing: P.leading + sp(0.35em), justify: true)
#set list(
  marker: text(font: "Font Awesome 7 Free", weight: 900, size: 0.85em, fa-solid.angle-right),
  indent: 0.3em, body-indent: 0.6em, spacing: P.leading + sp(0.25em),
)
#show link: set text(fill: theme.link)
#show strong: set text(weight: "bold")

// ------------------------------------------------------------------ building blocks
// The class's \section: \Large bold accent title with icon, \titlerule underneath.
// Text frames end at the last baseline, so gaps use the default block spacing plus padding.
#let section(key, title: none) = {
  block(inset: (top: sp(0.5em)), sticky: true, below: P.leading + sp(0.1em), {
    set text(size: 1.4em, fill: theme.accent)
    box(icon(section-icons.at(key, default: "star"), fill: theme.accent))
    h(0.25em)
    text(weight: "bold", if title != none { title } else { L.sections.at(key, default: key) })
    v(0.1em, weak: false)
    line(length: 100%, stroke: 0.4pt + theme.rule)
  })
}

#let header() = {
  let b = cv.basics
  let contact(c) = {
    let body = if "url" in c {
      let label = if c.icon in ("email", "github") { text(font: mono, size: 0.95em, c.text) } else { c.text }
      link(c.url, label)
    } else { c.text }
    box[#icon(c.icon)#h(0.25em)#body]
  }
  let photo = b.at("photo", default: none)
  grid(
    columns: if photo != none { (1fr, 6.8em) } else { (1fr,) },
    column-gutter: 1em,
    align: (left + horizon, right + horizon),
    {
      text(size: 1.75em, weight: "bold", fill: theme.accent, b.name)
      if "name_alt" in b { h(0.6em); text(size: 1.15em, fill: theme.muted, b.name_alt) }
      if "headline" in b {
        block(above: 1.0em, below: 0pt, text(size: 1.2em, md(b.headline)))
      }
      for (i, row) in b.at("contact_rows", default: ()).enumerate() {
        block(above: if i == 0 { 1.1em } else { 0.75em }, below: 0pt, row.map(contact).join(h(1em)))
      }
    },
    if photo != none {
      image(data-dir + "/" + photo, width: 6.8em, height: 6.8em, fit: "cover")
    },
  )
}

#let highlights(items) = context {
  let items = visible(items)
  let card-body(it) = align(center, {
    let big = it.value.clusters().len() <= 6
    text(size: if big { 1.45em } else { 1.1em }, weight: "bold", fill: theme.emph, md(it.value))
    v(sp(0.25em), weak: true)
    text(size: 0.82em, fill: theme.muted, md(it.label))
  })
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

// The class's abstract: a paragraph with a 2em first-line indent in Chinese.
#let summary(s) = if type(s) == str {
  par(first-line-indent: (amount: if lang == "zh" { 2em } else { 0em }, all: true), md(s))
} else { list(..visible(s).map(md)) }

// Right-aligned date column + vertical rule + content, like the class's tabular environments.
#let date-col = if lang == "zh" { 5.2em } else { 7.6em }
#let entries(rows, rule: true, row-gap: 0.35em, first-col: date-col) = grid(
  columns: (first-col, 1fr),
  column-gutter: 0pt,
  inset: (x: 0.6em, y: 0pt),
  // Cell frames end at the last baseline, so the gutter must exceed the leading.
  row-gutter: P.leading + sp(row-gap),
  align: (right + top, left + top),
  ..if rule { (grid.vline(x: 1, stroke: 0.4pt + theme.rule),) } else { () },
  ..rows.flatten(),
)
// End date above start date, as in the class.
#let dates(start, end) = {
  fmt-date(end)
  linebreak()
  fmt-date(start)
}
#let bullet-sep = h(0.4em) + sym.bullet + h(0.4em)

#let experience-row(e) = {
  let d = duration(e.start, e.end)
  let show-d = layout.at("experience_duration", default: true) and d != none
  let line2 = (
    if "role" in e { md(e.role) },
    if "summary" in e and layout.at("experience_notes", default: true) { md(e.summary) },
  )
  (
    dates(e.start, e.end),
    {
      text(weight: "bold", md(e.org))
      if "team" in e { bullet-sep; text(weight: "bold", md(e.team)) }
      if show-d { if lang == "zh" [（#d）] else [ (#d)] }
      linebreak()
      line2.filter(x => x != none).join(bullet-sep)
    },
  )
}

#let education-row(ed) = (
  dates(ed.start, ed.end),
  {
    text(weight: "bold", md(ed.school))
    if "college" in ed { bullet-sep; md(ed.college) }
    linebreak()
    ("major", "degree").filter(k => k in ed).map(k => md(ed.at(k))).join(bullet-sep)
    if "note" in ed { linebreak(); text(fill: theme.muted, md(ed.note)) }
  },
)

#let label(body) = text(weight: "bold", fill: theme.emph, body)

// One work item: "[Tag] text", then numbered sub-points "<1> ...", as in the original resume.
#let work-item-body(it) = {
  if type(it) == str { return md(it) }
  if "tag" in it { tag(it.tag); h(0.3em) }
  md(it.text)
  for (i, d) in visible(it.at("details", default: ())).enumerate() {
    linebreak()
    text(weight: "bold", "<" + str(i + 1) + ">")
    h(0.35em)
    md(d)
  }
}
// The first item continues the "主要工作：" line; later items start new blocks.
#let work-items(items) = {
  label(L.work)
  for (i, it) in items.enumerate() {
    if i == 0 { work-item-body(it) } else { block(above: P.leading + sp(0.3em), below: 0pt, work-item-body(it)) }
  }
}

#let project-row(e, p) = (
  dates(p.at("start", default: e.start), p.at("end", default: e.end)),
  {
    block(below: P.leading, sticky: true, text(weight: "bold", fill: theme.emph, {
      md(e.org)
      if "team" in e { " / " + md(e.team) }
      bullet-sep
      md(p.name)
    }))
    let items = visible(p.at("items", default: ()))
    let parts = ()
    if "background" in p { parts.push({ label(L.background); md(p.background) }) }
    if items.len() > 0 { parts.push(work-items(items)) }
    list(..parts)
  },
)

// Label column sized to the longest label so labels like "工具 & AI" never wrap.
#let skills(items) = entries(
  visible(items).map(s => (text(weight: "bold", md(s.label)), md(s.text))),
  rule: false, row-gap: 0.2em, first-col: auto,
)

#let projects(items) = list(..visible(items).map(pr => {
  text(weight: "bold", if "url" in pr { link(pr.url, md(pr.name)) } else { md(pr.name) })
  if "stats" in pr { h(0.4em); text(fill: theme.muted, md(pr.stats)) }
  L.colon
  md(pr.text)
}))

#let awards(items) = list(..visible(items).map(md))

#let project-rows() = {
  let rows = ()
  for e in visible(cv.experience) {
    for p in visible(e.at("projects", default: ())) { rows.push(project-row(e, p)) }
  }
  rows
}

#let renderers = (
  highlights: () => highlights(cv.highlights),
  summary: () => summary(cv.summary),
  experience: () => entries(visible(cv.experience).map(experience-row)),
  project_experience: () => entries(project-rows(), row-gap: 0.7em),
  skills: () => skills(cv.skills),
  education: () => entries(visible(cv.education).map(education-row)),
  projects: () => projects(cv.projects),
  awards: () => awards(cv.awards),
)

// ------------------------------------------------------------------ document
#header()

#for key in layout.at("sections", default: ("summary", "education", "experience", "skills", "project_experience")) {
  let source = if key == "project_experience" { "experience" } else { key }
  if source in cv and key in renderers {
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
