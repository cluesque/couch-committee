// The pretend list on the home page: drag the handles (or use the arrow keys on them) to reorder,
// and mark things as watched. Nothing is saved. The page reads fine without this script.
(() => {
  const list = document.querySelector("[data-demo-list]")
  if (!list) return

  const status = document.querySelector("[data-demo-status]")
  const reset = document.querySelector("[data-demo-reset]")
  const original = list.innerHTML

  const say = (message) => { status.textContent = message }
  const nameOf = (row) => row.querySelector("strong").textContent
  const placeOf = (row) => [ ...list.children ].indexOf(row) + 1
  const announcePlace = (row) => say(`${nameOf(row)} is now number ${placeOf(row)} of ${list.children.length}.`)

  let dragged = null
  let startPlace = null

  list.addEventListener("pointerdown", (event) => {
    const handle = event.target.closest(".handle")
    if (!handle || event.button !== 0) return

    // Stops text selection, but also focus, which the arrow keys need.
    event.preventDefault()
    handle.focus({ focusVisible: false })
    dragged = handle.closest(".row")
    startPlace = placeOf(dragged)
    dragged.classList.add("dragging")
  })

  // Moves the neighbors past the dragged row, never the row itself, so its handle keeps the pointer.
  document.addEventListener("pointermove", (event) => {
    if (!dragged) return

    const middle = (row) => {
      const box = row.getBoundingClientRect()
      return box.top + box.height / 2
    }

    let previous, next
    while ((previous = dragged.previousElementSibling) && event.clientY < middle(previous)) dragged.after(previous)
    while ((next = dragged.nextElementSibling) && event.clientY > middle(next)) dragged.before(next)
  })

  const drop = () => {
    if (!dragged) return

    dragged.classList.remove("dragging")
    if (placeOf(dragged) !== startPlace) announcePlace(dragged)
    dragged = null
  }
  document.addEventListener("pointerup", drop)
  document.addEventListener("pointercancel", drop)

  list.addEventListener("keydown", (event) => {
    const handle = event.target.closest(".handle")
    if (!handle || ![ "ArrowUp", "ArrowDown" ].includes(event.key)) return

    event.preventDefault()
    const row = handle.closest(".row")
    if (event.key === "ArrowUp") row.previousElementSibling?.before(row)
    else row.nextElementSibling?.after(row)
    handle.focus()
    announcePlace(row)
  })

  list.addEventListener("click", (event) => {
    const button = event.target.closest("[data-watch]")
    if (!button) return

    const row = button.closest(".row")
    const name = nameOf(row)
    const next = Number(row.dataset.next)
    const last = Number(row.dataset.episodes)

    if (next && next < last) {
      row.dataset.next = next + 1
      row.querySelector("[data-next-number]").textContent = next + 1
      say(`Watched episode ${next} of ${name}. Episode ${next + 1} is up next.`)
    } else {
      const neighbor = row.nextElementSibling || row.previousElementSibling
      row.remove()
      const focusable = neighbor?.querySelector("[data-watch], .handle") || reset
      reset.hidden = false
      focusable.focus()
      say(`${name} is finished. In the app, it moves to the list’s History.`)
    }
    reset.hidden = false
  })

  reset.addEventListener("click", () => {
    list.innerHTML = original
    reset.hidden = true
    list.querySelector(".handle").focus()
    say("The list is back to how it started.")
  })
})()
