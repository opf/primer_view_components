# Guideline, primitives and pattern pages

Lookbook has three folders of design documentation from Primer, next to the component previews:

| Lookbook section | Files | Content |
| --- | --- | --- |
| Guidelines | `previews/pages/guidelines/` | Usage and accessibility guidelines for each component that has a Rails implementation |
| Primitives | `previews/pages/primitives/` | Primer's design tokens: color, size and typography |
| Patterns | `previews/pages/patterns/` | UI patterns such as saving, loading, navigation and forms |

Images and videos for all three are in `demo/public/images/guidelines/`.

## Where the content comes from

The pages were converted once from the [primer/design](https://github.com/primer/design) repository at commit [`87f799f`](https://github.com/primer/design/tree/87f799f202ec95df15c99f473c9c0c803da8e6b3/content), its last commit before GitHub archived it in July 2025. primer/design is © GitHub, Inc. under the MIT License. Each section's About page carries the attribution; keep it there.

Some of primer.style isn't included:

* **Scenario patterns** were added to primer.style after primer/design was archived, and aren't in any public Primer repository.
* **Forms in Rails** only pointed to the forms framework docs, which are already in `previews/pages/forms/`. Links to it go there.
* **Forms in React** and other React-only pages.

## Editing the pages

The files in this repository are the only copy of the content: edit them directly. Upstream Primer has no new content to pull, and `script/merge-upstream` doesn't touch these folders.

The pages are Lookbook pages (Markdown with ERB, `.md.erb`). Lookbook picks up changes without a restart. A few things to keep in mind:

* **Images and videos** must be served by the demo app: put the file in `demo/public/images/guidelines/` and reference it as `/images/guidelines/<file>`. Don't link to images on external servers. `demo/` isn't in the gemspec's `files`, so media aren't shipped in the gem.
* **Links between pages** are relative (`button`, `../patterns/saving`), so they work wherever Lookbook is mounted. Pages that aren't included here link to [primer.style](https://primer.style).
* **Live examples:** guideline pages start with `<%= embed ...Preview, :playground %>`, which renders the component's `playground` preview. Escape any literal `<%` in text as `<%%`.

## The Guidelines tab

Each guideline page lists the components it covers in its front matter:

```yaml
data:
  components:
    - Primer::Beta::Button
    - Primer::ButtonComponent
```

The demo app adds a Guidelines tab to the preview inspector that shows the pages listing the preview's component. It renders the same page files, leaving out the live example, so there is still only one copy of the content. The tab is registered in `demo/config/application.rb` and rendered by `demo/app/views/lookbook/panels/_guidelines.html.erb`.

When you add a component, add its class to the `components` list of the matching guideline page to give its previews a Guidelines tab.

## OpenProject's Lookbook

OpenProject's Lookbook doesn't show these pages yet. It only loads pages from its own `lookbook/docs`, the Guidelines tab is part of the demo app rather than the gem, and the media aren't shipped in the gem. Showing them there would need OpenProject to add `previews/pages` from the gem to its `page_paths`, register the panel, and serve the media.

## Dependencies

Nothing beyond the usual setup: the pages and the Guidelines tab only use Lookbook and gems it already depends on (Redcarpet and Nokogiri).
