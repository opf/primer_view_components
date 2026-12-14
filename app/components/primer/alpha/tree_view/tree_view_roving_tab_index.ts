import {TreeViewElement} from './tree_view'
import {FocusKeys, focusZone} from '@primer/behaviors'

// This code was adapted from the roving tab index implementation in primer/react, see:
// https://github.com/primer/react/blob/f9785343716435f43e3d82482b057a17bd345c25/packages/react/src/TreeView/useRovingTabIndex.ts
export function useRovingTabIndex(containerEl: TreeViewElement) {
  // TODO: Initialize focus to the aria-current item if it exists
  focusZone(containerEl, {
    bindKeys: FocusKeys.ArrowVertical | FocusKeys.ArrowHorizontal | FocusKeys.HomeAndEnd | FocusKeys.Backspace,
    getNextFocusable: (_direction, from, event) => {
      if (!(from instanceof HTMLElement)) return

      return getNextFocusableElement(from, event) ?? from
    },
    focusInStrategy: () => {
      let currentItem = containerEl.querySelector('[aria-current]')
      currentItem = currentItem?.checkVisibility() ? currentItem : null

      const firstItem = containerEl.querySelector('[role="treeitem"]')

      // Focus the aria-current item if it exists
      if (currentItem instanceof HTMLElement) {
        return currentItem
      }

      // Otherwise, focus the activeElement if it's a treeitem
      if (
        document.activeElement instanceof HTMLElement &&
        containerEl.contains(document.activeElement) &&
        document.activeElement.getAttribute('role') === 'treeitem'
      ) {
        return document.activeElement
      }

      // Otherwise, focus the first treeitem
      return firstItem instanceof HTMLElement ? firstItem : undefined
    },
  })
}

// DOM utilities used for focus management

function getNextFocusableElement(activeElement: HTMLElement, event: KeyboardEvent): HTMLElement | undefined {
  const elementState = getElementState(activeElement)

  // Reference: https://www.w3.org/WAI/ARIA/apg/patterns/treeview/#keyboard-interaction-24
  switch (`${elementState} ${event.key}`) {
    case 'open ArrowRight':
      // Focus first child node
      return getFirstChildElement(activeElement)

    case 'open ArrowLeft':
      // Close node; don't change focus
      return

    case 'closed ArrowRight':
      // Open node; don't change focus
      return

    case 'closed ArrowLeft':
      // Focus parent element
      return getParentElement(activeElement)

    case 'end ArrowRight':
      // Do nothing
      return

    case 'end ArrowLeft':
      // Focus parent element
      return getParentElement(activeElement)
  }

  // ArrowUp, ArrowDown, Home and End behavior is the same regardless of element state
  switch (event.key) {
    case 'ArrowUp':
      // Focus previous visible element
      return getVisibleElement(activeElement, 'previous')

    case 'ArrowDown':
      // Focus next visible element
      return getVisibleElement(activeElement, 'next')

    case 'Home':
      // Focus first visible element
      return getBoundaryVisibleElement(activeElement, 'first')

    case 'End':
      // Focus last visible element
      return getBoundaryVisibleElement(activeElement, 'last')

    case 'Backspace':
      return getParentElement(activeElement)
  }
}

export function getElementState(element: HTMLElement): 'open' | 'closed' | 'end' {
  if (element.getAttribute('role') !== 'treeitem') {
    throw new Error('Element is not a treeitem')
  }

  switch (element.getAttribute('aria-expanded')) {
    case 'true':
      return 'open'
    case 'false':
      return 'closed'
    default:
      return 'end'
  }
}

function createTreeItemWalker(root: Node): TreeWalker {
  return document.createTreeWalker(root, NodeFilter.SHOW_ELEMENT, node => {
    if (!(node instanceof HTMLElement)) return NodeFilter.FILTER_SKIP
    return node.getAttribute('role') === 'treeitem' ? NodeFilter.FILTER_ACCEPT : NodeFilter.FILTER_SKIP
  })
}

function getVisibleElement(element: HTMLElement, direction: 'next' | 'previous'): HTMLElement | undefined {
  const root = element.closest('[role=tree]')

  if (!root) return

  const walker = createTreeItemWalker(root)

  let current = walker.firstChild()

  while (current !== element) {
    current = walker.nextNode()
  }

  let next = direction === 'next' ? walker.nextNode() : walker.previousNode()

  // If next element is nested inside a collapsed subtree, continue iterating
  while (next instanceof HTMLElement && collapsedParent(next, root)) {
    next = direction === 'next' ? walker.nextNode() : walker.previousNode()
  }

  return next instanceof HTMLElement ? next : undefined
}

function getBoundaryVisibleElement(element: HTMLElement, boundary: 'first' | 'last'): HTMLElement | undefined {
  const root = element.closest('[role=tree]')

  if (!root) return

  const walker = createTreeItemWalker(root)

  if (boundary === 'first') {
    let first = walker.firstChild()

    // If first element is nested inside a collapsed subtree, continue iterating
    while (first instanceof HTMLElement && collapsedParent(first, root)) {
      first = walker.nextNode()
    }

    return first instanceof HTMLElement ? first : undefined
  }

  let last: Node | null = null
  let current = walker.nextNode()

  while (current) {
    last = current
    current = walker.nextNode()
  }

  // If last element is nested inside a collapsed subtree, continue iterating backwards
  while (last instanceof HTMLElement && collapsedParent(last, root)) {
    last = walker.previousNode()
  }

  return last instanceof HTMLElement ? last : undefined
}

function collapsedParent(node: Element, root: Element): Element | null {
  for (const ancestor of root.querySelectorAll('[role=treeitem][aria-expanded=false]')) {
    if (node === ancestor) continue

    if (ancestor.closest('li')?.contains(node)) {
      return ancestor
    }
  }

  return null
}

function getFirstChildElement(element: HTMLElement): HTMLElement | undefined {
  // the node's sub-tree (`[role=group]`) is normally a direct sibling of the
  // node's own content container. While the sub-tree is still loading asynchronously, though, the
  // group is nested one level deeper inside a `tree-view-include-fragment`
  // wrapper (which is itself `role="treeitem"`), so search descendants of the
  // enclosing <li> rather than requiring the group to be a direct child
  const group = element.closest('li')?.querySelector('[role=group]')
  // skip hidden children, eg. the loading indicator stays in the DOM
  // (hidden) after a failed load, with the error message as its visible
  // sibling taking its place
  const firstChild = group?.querySelector('[role=treeitem]:not([hidden])')
  return firstChild instanceof HTMLElement ? firstChild : undefined
}

function getParentElement(element: HTMLElement): HTMLElement | undefined {
  const group = element.closest('[role=group]')
  // the parent node's own treeitem is the first treeitem inside the parent's
  // <li>, appearing before the group (sub-tree) itself in document order;
  // `closest('li')` (rather than `parentElement`) is needed because, while
  // loading asynchronously, the group sits one level deeper inside a
  // `tree-view-include-fragment` wrapper
  const parent = group?.closest('li')?.querySelector('[role=treeitem]')
  return parent instanceof HTMLElement ? parent : undefined
}
