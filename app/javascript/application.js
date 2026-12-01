// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import "@hotwired/turbo-rails"
import "controllers"
import { Modal } from "bootstrap"

// Turbo keeps a copy of each page to show again on Back and Forward. Leaving a page with a dialog
// open (a phone's back button while an Add confirmation is up, say) would keep it in that copy,
// stuck open, so close it first.
document.addEventListener("turbo:before-cache", () => {
  document.querySelectorAll(".modal.show").forEach((element) => Modal.getInstance(element)?.hide())
})
