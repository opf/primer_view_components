import AnchoredPositionElement from '../../anchored_position'
import {FocusKeys, focusTrap, focusZone} from '@primer/behaviors'
import type {Direction} from '@primer/behaviors'
import {ActionMenuElement} from './action_menu_element'

type StackEntry = {
  element: AnchoredPositionElement
  abortController: AbortController
}

export class ActionMenuFocusZoneStack {
  #stack: StackEntry[]

  constructor() {
    this.#stack = []
  }

  get current(): StackEntry | undefined {
    return this.#stack[this.#stack.length - 1]
  }

  push(next: AnchoredPositionElement, options: {trapFocus: boolean} = {trapFocus: true}) {
    const {trapFocus} = options
    this.#stack.push({element: next, abortController: this.#setupFocusZone(next, trapFocus)})
  }

  // Pops and aborts the top entry, or the given element and every entry above it.
  pop(target?: AnchoredPositionElement) {
    if (target) {
      if (!this.#includes(target)) return
      this.popAbove(target)
    }

    this.#popTop()
  }

  // Pops and aborts every entry above (not including) the given element.
  popAbove(element: AnchoredPositionElement) {
    if (!this.#includes(element)) return

    while (this.current && this.current.element !== element) this.#popTop()
  }

  // Drops and aborts every entry whose element is no longer live, for example
  // an overlay that other code removed while it was open. Its toggle event
  // never reaches the menu, so nothing else pops it.
  prune(isLive: (element: AnchoredPositionElement) => boolean) {
    this.#stack = this.#stack.filter(entry => {
      if (isLive(entry.element)) return true
      entry.abortController.abort()
      return false
    })
  }

  clear() {
    while (this.current) this.#popTop()
  }

  #popTop() {
    this.#stack.pop()?.abortController.abort()
  }

  #includes(element: AnchoredPositionElement): boolean {
    return this.#stack.some(entry => entry.element === element)
  }

  #setupFocusZone(containerEl: AnchoredPositionElement, trapFocus: boolean): AbortController {
    const focusZoneAbortController = focusZone(containerEl, {
      bindKeys: FocusKeys.ArrowVertical | FocusKeys.HomeAndEnd | FocusKeys.PageUpDown | FocusKeys.Backspace,
      focusOutBehavior: 'wrap',

      focusableElementFilter: (element: HTMLElement): boolean => this.#isOwnItem(element, containerEl),

      getNextFocusable: (direction, from) => this.#nextShownItem(containerEl, direction, from),
    })

    // focusTrap() returns nothing when given a signal, so hand back the focus zone's
    // controller in both cases. Aborting it tears down the focus trap as well.
    if (trapFocus) {
      focusTrap(containerEl, undefined, focusZoneAbortController.signal)
    }

    return focusZoneAbortController
  }

  #isOwnItem(element: HTMLElement, containerEl: AnchoredPositionElement): boolean {
    return this.elementIsMenuItem(element) && element.closest('anchored-position') === containerEl
  }

  #nextShownItem(
    containerEl: AnchoredPositionElement,
    direction: Direction,
    from: Element | undefined,
  ): HTMLElement | undefined {
    const items = Array.from(
      containerEl.querySelectorAll<HTMLElement>(ActionMenuElement.validSelectors.join(',')),
    ).filter(item => this.#isOwnItem(item, containerEl) && item.checkVisibility())
    if (items.length === 0) return undefined

    // Focus may sit on a control inside an item, so look up the item itself.
    // -1 when focus is on none of them, so the next item is the first one.
    const fromItem = from?.closest<HTMLElement>(ActionMenuElement.validSelectors.join(','))
    const index = fromItem ? items.indexOf(fromItem) : -1

    switch (direction) {
      case 'start':
        return items[0]
      case 'end':
        return items[items.length - 1]
      case 'next':
        return items[(index + 1) % items.length]
      case 'previous':
        return items[index <= 0 ? items.length - 1 : index - 1]
    }
  }

  elementIsMenuItem(element: HTMLElement): boolean {
    return this.#validItemRoles.includes(element.getAttribute('role') || '')
  }

  get #validItemRoles(): string[] {
    return ActionMenuElement.validItemRoles
  }

  get isEmpty(): boolean {
    return this.#stack.length === 0
  }
}
