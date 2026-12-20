// app/javascript/controllers/carousel_controller.js
import { Controller } from "@hotwired/stimulus"

// The home page's rings of app cards (home page Block 3, Q-B10). The page renders a plain list of cards;
// on a wide screen with motion allowed, this turns it into a 3D ring:
// * only the front card can be opened, and only its link is in the Tab order;
// * Next / Previous, the arrow keys, a drag, or a click on a side card turn the ring; it never turns by itself;
// * with "reduce motion" on, or on a phone, the CSS lays the list flat (a row or a swipe row) and every
//   link works as usual.
// data-front="true" marks the front card; data-carousel-ready="true" says the controller is connected.
export default class extends Controller {
  static targets = [ "track", "item" ]

  connect() {
    this.index = 0
    this.media = window.matchMedia("(prefers-reduced-motion: no-preference) and (min-width: 48rem)")
    this.onMedia = () => this.render()
    this.media.addEventListener("change", this.onMedia)
    this.onResize = () => this.render()
    window.addEventListener("resize", this.onResize)
    this.render()
    this.element.dataset.carouselReady = "true"
  }

  disconnect() {
    this.media.removeEventListener("change", this.onMedia)
    window.removeEventListener("resize", this.onResize)
  }

  get ring() {
    return this.media.matches && this.itemTargets.length > 1
  }

  next() { this.turn(1) }

  previous() { this.turn(-1) }

  turn(steps) {
    const count = this.itemTargets.length
    this.index = ((this.index + steps) % count + count) % count
    this.render()
  }

  key(event) {
    if (!this.ring) return
    if (event.key === "ArrowRight") { event.preventDefault(); this.next() }
    if (event.key === "ArrowLeft") { event.preventDefault(); this.previous() }
  }

  // A click on a card that isn't at the front brings it there instead of opening it; a click that ends a
  // drag does nothing.
  select(event) {
    if (!this.ring) return
    if (this.dragged) { event.preventDefault(); this.dragged = false; return }

    const item = event.target.closest("[data-carousel-target='item']")
    if (!item) return
    const index = this.itemTargets.indexOf(item)
    if (index !== this.index) {
      event.preventDefault()
      this.index = index
      this.render()
    }
  }

  // Images and links would start the browser's own drag and cancel the pointer events.
  noDrag(event) {
    if (this.ring) event.preventDefault()
  }

  dragStart(event) {
    if (!this.ring || event.button > 0) return
    this.startX = event.clientX
    this.dragged = false
    const move = (e) => { if (Math.abs(e.clientX - this.startX) > 8) this.dragged = true }
    // A scroll that starts on the ring ends in pointercancel, not pointerup: stop listening either way.
    const stop = () => {
      window.removeEventListener("pointermove", move)
      window.removeEventListener("pointerup", end)
      window.removeEventListener("pointercancel", stop)
    }
    const end = (e) => {
      stop()
      // The click that ends a drag comes straight after pointerup; once it has been swallowed, forget the
      // drag so a later Enter on the front link isn't swallowed too.
      setTimeout(() => { this.dragged = false }, 0)
      const dx = e.clientX - this.startX
      if (Math.abs(dx) < 30) return
      const width = this.itemTargets[0].offsetWidth || 200
      this.turn(-Math.sign(dx) * Math.max(1, Math.round(Math.abs(dx) / width)))
    }
    window.addEventListener("pointermove", move)
    window.addEventListener("pointerup", end)
    window.addEventListener("pointercancel", stop)
  }

  render() {
    const ring = this.ring
    const count = this.itemTargets.length
    const step = 360 / count
    this.element.classList.toggle("home-ring--3d", ring)

    if (ring) {
      const width = this.itemTargets[0].offsetWidth
      const radius = Math.round(width / 2 / Math.tan(Math.PI / count)) + 24
      this.element.style.setProperty("--ring-radius", `${radius}px`)
      // Seen from slightly above, like the reference ring.
      this.trackTarget.style.transform = `translateZ(-${radius}px) rotateX(-6deg) rotateY(${-this.index * step}deg)`
    } else {
      this.element.style.removeProperty("--ring-radius")
      this.trackTarget.style.removeProperty("transform")
    }

    this.itemTargets.forEach((item, i) => {
      const front = !ring || i === this.index
      item.dataset.front = String(ring && i === this.index)
      item.style.setProperty("--ring-angle", `${i * step}deg`)
      item.querySelectorAll("a").forEach((link) => {
        if (front) link.removeAttribute("tabindex")
        else link.setAttribute("tabindex", "-1")
      })
    })
  }
}
