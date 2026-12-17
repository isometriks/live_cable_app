import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="chat-scroll"
//
// Keeps the newest message in view unless the reader has scrolled up to read
// earlier ones. The events come from the Rooms::Chat component and fire once
// the frame's rows are on the page.
export default class extends Controller {
  static targets = ["viewport", "input"]

  connect() {
    this.toEnd()
  }

  // scroll on the viewport: whether the reader is at the newest message
  track() {
    const { scrollHeight, scrollTop, clientHeight } = this.viewportTarget
    this.pinned = scrollHeight - scrollTop - clientHeight < 40
  }

  // chat:message-received; your own message always scrolls into view
  received({ detail }) {
    if (this.pinned || detail.mine) this.toEnd()
  }

  // chat:room-opened
  toEnd() {
    this.viewportTarget.scrollTop = this.viewportTarget.scrollHeight
    this.pinned = true
  }

  // Load earlier: browsers don't anchor a scroller that is at its top, which
  // is where this button is, so keep the reader's place by hand
  holdPlace() {
    const { scrollHeight, scrollTop } = this.viewportTarget
    this.heldFromEnd = scrollHeight - scrollTop
  }

  // chat:earlier-loaded
  keepPlace() {
    this.viewportTarget.scrollTop = this.viewportTarget.scrollHeight - this.heldFromEnd
  }

  // chat:editing: bring the row's form into view and put the cursor in it
  reveal({ detail }) {
    const row = document.getElementById(detail.id)
    row?.scrollIntoView({ block: "nearest" })
    row?.querySelector("input")?.focus()
  }

  // chat:sent
  focusInput() {
    this.inputTarget.focus()
  }
}
