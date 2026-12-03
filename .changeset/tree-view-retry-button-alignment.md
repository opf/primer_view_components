---
'@openproject/primer-view-components': patch
---

Align the Retry button of `Primer::Alpha::TreeView::LoadingFailureMessage` with the failure text using CSS instead of an inline style and a spacer element. The button now has a `TreeViewFailureMessageButton` class, merged with any `classes` passed in `retry_button_arguments`.
