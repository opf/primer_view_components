# Guideline, primitives and pattern pages

Lookbook has four folders of design documentation from Primer, next to the component previews:

| Lookbook section | Files                           | Content                                                             |
| ---------------- | ------------------------------- | ------------------------------------------------------------------- |
| Guidelines       | `previews/pages/guidelines/`    | Usage guidelines for each component                                 |
| Accessibility    | `previews/pages/accessibility/` | Accessibility guidelines for each component that has them           |
| Primitives       | `previews/pages/primitives/`    | Primer's design tokens: color, size and typography                  |
| Patterns         | `previews/pages/patterns/`      | UI patterns such as saving, loading, navigation and forms           |

## Where the content comes from

The pages were converted once from the [primer/design](https://github.com/primer/design) repository at commit [`87f799f`](https://github.com/primer/design/tree/87f799f202ec95df15c99f473c9c0c803da8e6b3/content), its last commit before GitHub archived it in July 2025.

## Licenses

* **Copyright notice:** each page ends with a notice crediting GitHub, Inc., linking to the source file and the license, and giving the date of the version taken: the date of the last primer/design commit that changed the content shown on that page (not counting changes the conversion leaves out, such as front matter fields or staff-only sections). Keep the notice on every page. If you change a page's content, leave the notice as it is: it describes the version taken from Primer, and this repository's history records the changes made since.

* **Text** is © GitHub, Inc. under primer/design's [MIT License](https://github.com/primer/design/blob/87f799f202ec95df15c99f473c9c0c803da8e6b3/LICENSE). Each section's About page carries the attribution; keep it there. This repository's [`LICENSE.txt`](../../LICENSE.txt) is the same MIT license with the same copyright holder.
* **Inline SVG icons** are Octicons, which are part of the primer/design files and also MIT-licensed in [primer/octicons](https://github.com/primer/octicons/blob/main/LICENSE).
* **Images and videos** aren't covered by any license. primer/design shows them from GitHub attachment uploads (`user-images.githubusercontent.com`, `github.com/user-attachments/…` and `github.com/primer/{design,primitives,react}/assets/…`), not from files in the repository, so the repository's MIT license doesn't apply to them. [GitHub's Terms of Service](https://docs.github.com/en/site-policy/github-terms/github-terms-of-service#5-license-grant-to-other-users) only allow public content to be used through GitHub itself. The pages therefore don't copy or embed them: each one is a link ("Image on GitHub", "Video on GitHub") to the original upload. Keep it that way, unless GitHub confirms a license that covers them.

Some of primer.style isn't included:

* **Scenario patterns** were added to primer.style after primer/design was archived, and aren't in any public Primer repository.
* **Forms** only pointed to the forms framework docs, which are already in `previews/pages/forms/`. Links to it go there.
* **Pages about components and features this library doesn't have.**

## Editing the pages

The files in this repository are the only copy of the content: edit them directly. Upstream Primer has no new content to pull, and `script/merge-upstream` doesn't touch these folders.

The pages are Lookbook pages (Markdown with ERB, `.md.erb`). Lookbook picks up changes without a restart. A few things to keep in mind:

* **Describe this library's components:** the guideline and accessibility pages describe the components in this repository, and nothing else. Primer's text has been edited to match their arguments, slots and behaviour, and guidance for features they don't have has been removed. Keep it that way: when a component changes, update its pages to match; don't mention other implementations or features the components don't have. Code samples are ERB, with `<%` escaped as `<%%`.

* **Images and videos:** don't add copies of Primer's images or videos, and don't embed them from GitHub; link to them, as the existing pages do. Your own images need a license that allows them to be shipped in this MIT-licensed gem, because `previews/` is in the gemspec's `files`.
* **Links between pages** are relative (`button`, `../patterns/saving`), so they work wherever Lookbook is mounted. Pages that aren't included here link to [primer.style](https://primer.style).
* **Live examples:** guideline and accessibility pages start with `<%= embed ...Preview, :playground %>`, which renders the component's `playground` preview. Escape any literal `<%` in text as `<%%`.

## The Guidelines and Accessibility tabs

Each guideline and accessibility page lists the components it covers in its front matter:

```yaml
data:
  components:
    - Primer::Beta::Button
    - Primer::ButtonComponent
```

The demo app adds Guidelines and Accessibility tabs to the preview inspector. Each one shows the pages in its folder (`guidelines/` or `accessibility/`) that list the preview’s component. It renders the same page files, leaving out the live example because the preview is already shown, so there is still only one copy of the content. The tabs are registered in `demo/config/application.rb` and rendered by `demo/app/views/lookbook/panels/_component_pages.html.erb`.

When you add a component, add its class to the `components` list of the matching guideline and accessibility pages to give its previews these tabs.

## Accessibility pages

Primer's guidelines put the accessibility guidance at the end of each component's page, in an `## Accessibility` or `## Accessibility and usability expectations` section that runs up to the related links or the copyright notice. Here that section is a separate page in `previews/pages/accessibility/`, with the same name, front matter, live example and copyright notice as the guideline page it was taken from. Guideline pages without accessibility guidance have no accessibility page.

The Navigation pattern page keeps its accessibility section, because it isn't about a single component.
