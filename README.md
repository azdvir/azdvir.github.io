# azdvir.github.io

Personal academic website of Amit Dvir, Ariel University. Built with plain Jekyll: the layouts, styles and scripts live in this repository.

## Run locally

Requires Ruby 3.3 (on Windows: RubyInstaller with DevKit).

```bash
bundle install
bundle exec jekyll serve --livereload
```

Then open http://localhost:4000.

## Where things live

| What | Where |
|---|---|
| Name, roles, photo, profile links | `_data/profile.yml` |
| Main menu | `_data/navigation.yml` |
| Publications (source of truth) | `_bibliography/papers.bib` |
| Home page | `index.html` |
| Inner pages | `research.html`, `research/*.md`, `publications.html`, `lab.html`, `teaching.html`, `news.html`, `cv.html`, `contact.html` |
| Layouts and partials | `_layouts/`, `_includes/` |
| Styles and scripts | `assets/css/main.css`, `assets/js/main.js` |
| Students, CV, lab, news | `_data/students.yml`, `_data/cv.yml`, `_data/lab.yml`, `_data/news.yml` |
| Research lines and venue names | `_data/research_lines.yml`, `_data/venues.yml`, `_data/pub_overrides.yml` |
