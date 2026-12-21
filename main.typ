#import "lib.typ": project
#import "@preview/codly:2.0.0" as codly

#show raw.where(block: true): set text(size: 7.5pt)
#show raw.where(block: true): codly.new
#show: codly.lang-set_(display-name: false)
#show codly.selector(): set text(size: 7.5pt)

#set page(paper: "a4", margin: (x: 2cm, y: 2.5cm), numbering: "1")
#set text(font: "New Computer Modern", size: 11pt)

#set par(justify: true, leading: 0.62em)

#show raw: set text(hyphenate: true)

#counter(page).update(1)

#set par(justify: false)
#align(center)[
  #text(15pt, weight: "bold")[
    ArrowETL: An Arrow-based Batch-First ETL Runtime with Python Interoperability
  ]
  #v(1.5em)

  #let person((name, user)) = align(center)[
    #name \
    #text(9.5pt, fill: luma(90))[#user\@student.aau.dk]
  ]

  #let people = (
    ("Anders Mariegaard", "amarie20"),
    ("Andreas Mertz", "amertz22"),
    ("Simon Melgaard Skelkjær", "sskelk21"),
  )

  #align(center)[
    #block(width: 95%)[
      #grid(
        columns: (1fr,) * 6,
        column-gutter: 1em,
        row-gutter: 0.8em,
        ..people.slice(0, 3).map(p => grid.cell(colspan: 2, person(p))),
      )
    ]
  ]

  #v(1.2em)
  *Department of Computer Science, Aalborg University* \
  Aalborg, Denmark · Group
  #text(weight: "extrabold", fill: red)[ *PLACEHOLDER* ]

  #v(1.2em)
]
#set par(justify: true)

#set heading(numbering: "1.")

#columns(2)[
  #include "chapters/abstract.typ"
  #include "chapters/intro.typ"
  #include "chapters/background.typ"
  #include "chapters/design.typ"
  #include "chapters/implementation.typ"
  #include "chapters/experiment.typ"
  #include "chapters/results.typ"
  #include "chapters/discussion.typ"
  #include "chapters/relatedworks.typ"
  #include "chapters/conclusion.typ"
  #bibliography("works.bib")
]

#pagebreak()

#counter(heading).update(0)
#set heading(
  numbering: (..nums) => {
    let n = nums.pos()
    if n.len() == 1 {
      numbering("A", n.at(0))
    } else {
      let parts = n.enumerate().map(((i, v)) => numbering(if i == 0 { "A" } else { "1" }, v)).join(".")
      parts + "."
    }
  },
  supplement: [Appendix],
)
#show heading: it => {
  if it.numbering == none { return it }
  context {
    let num = (it.numbering)(..counter(heading).get())
    set heading(numbering: none)
    // The replacement heading would otherwise inherit and re-apply the
    // original heading's font scaling, so reset to the document base size.
    set text(size: 11pt)
    if it.level == 1 {
      heading(level: it.level, [Appendix #num: #it.body])
    } else {
      heading(level: it.level, [#num #it.body])
    }
  }
}

#counter(figure.where(kind: image)).update(0)
#counter(figure.where(kind: table)).update(0)
#set figure(numbering: n => "A." + str(n))

#include "appendix.typ"

