# Guideline, primitives and pattern pages

Lookbook has three folders of design documentation from Primer, next to the component previews:

| Lookbook section | Files | Content |
| --- | --- | --- |
| Guidelines | `previews/pages/guidelines/` | Usage and accessibility guidelines for each component that has a Rails implementation |
| Primitives | `previews/pages/primitives/` | Primer's design tokens: color, size and typography |
| Patterns | `previews/pages/patterns/` | UI patterns such as saving, loading, navigation and forms |

## Where the content comes from

The pages were converted once from the [primer/design](https://github.com/primer/design) repository at commit [`87f799f`](https://github.com/primer/design/tree/87f799f202ec95df15c99f473c9c0c803da8e6b3/content), its last commit before GitHub archived it in July 2025.

## Licenses

* **Copyright notice:** each page ends with a notice crediting GitHub, Inc., linking to the source file and the license, and giving the date of the version taken: the date of the last primer/design commit that changed the content shown on that page (not counting changes the conversion leaves out, such as front matter fields or staff-only sections). Keep the notice on every page. If you change a page's content, leave the notice as it is: it describes the version taken from Primer, and this repository's history records the changes made since.
* **Text** is © GitHub, Inc. under primer/design's [MIT License](https://github.com/primer/design/blob/87f799f202ec95df15c99f473c9c0c803da8e6b3/LICENSE). Each section's About page carries the attribution; keep it there. This repository's [`LICENSE.txt`](../../LICENSE.txt) is the same MIT license with the same copyright holder.
* **Inline SVG icons** are Octicons, which are part of the primer/design files and also MIT-licensed in [primer/octicons](https://github.com/primer/octicons/blob/main/LICENSE).
* **Images and videos** aren't covered by any license. primer/design shows them from GitHub attachment uploads (`user-images.githubusercontent.com`, `github.com/user-attachments/…` and `github.com/primer/{design,primitives,react}/assets/…`), not from files in the repository, so the repository's MIT license doesn't apply to them. [GitHub's Terms of Service](https://docs.github.com/en/site-policy/github-terms/github-terms-of-service#5-license-grant-to-other-users) only allow public content to be used through GitHub itself. The pages therefore don't copy or embed them: each one is a link ("Image on GitHub", "Video on GitHub") to the original upload. Keep it that way, unless GitHub confirms a license that covers them.

Some of primer.style isn't included:

* **Scenario patterns** were added to primer.style after primer/design was archived, and aren't in any public Primer repository.
* **Forms in Rails** only pointed to the forms framework docs, which are already in `previews/pages/forms/`. Links to it go there.
* **Forms in React** and other React-only pages.

## Editing the pages

The files in this repository are the only copy of the content: edit them directly. Upstream Primer has no new content to pull, and `script/merge-upstream` doesn't touch these folders.

The pages are Lookbook pages (Markdown with ERB, `.md.erb`). Lookbook picks up changes without a restart. A few things to keep in mind:

* **Images and videos:** don't add copies of Primer's images or videos, and don't embed them from GitHub; link to them, as the existing pages do. Your own images need a license that allows them to be shipped in this MIT-licensed gem, because `previews/` is in the gemspec's `files`.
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

OpenProject's Lookbook doesn't show these pages yet. It only loads pages from its own `lookbook/docs`, and the Guidelines tab is part of the demo app rather than the gem. Showing them there would need OpenProject to add `previews/pages` from the gem to its `page_paths` and register the panel; the pages themselves ship in the gem.

## Dependencies

Nothing beyond the usual setup: the pages and the Guidelines tab only use Lookbook and gems it already depends on (Redcarpet and Nokogiri).
