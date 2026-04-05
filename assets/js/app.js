// If you want to use Phoenix channels, run `mix help phx.gen.channel`
// to get started and then uncomment the line below.
// import "./user_socket.js"

// You can include dependencies in two ways.
//
// The simplest option is to put them in assets/vendor and
// import them using relative paths:
//
//     import "../vendor/some-package.js"
//
// Alternatively, you can `npm install some-package --prefix assets` and import
// them using a path starting with the package name:
//
//     import "some-package"
//
// If you have dependencies that try to import CSS, esbuild will generate a separate `app.css` file.
// To load it, simply add a second `<link>` to your `root.html.heex` file.

// Include phoenix_html to handle method=PUT/DELETE in forms and buttons.
import "phoenix_html"
// Establish Phoenix Socket and LiveView configuration.
import {Socket} from "phoenix"
import {LiveSocket} from "phoenix_live_view"
import {hooks as colocatedHooks} from "phoenix-colocated/vibe_phoenix"
import topbar from "../vendor/topbar"

const csrfToken = document.querySelector("meta[name='csrf-token']").getAttribute("content")
const locale = document.documentElement.lang || "en"
let syncedTimezone = null
const liveSocket = new LiveSocket("/live", Socket, {
  longPollFallbackMs: 2500,
  params: {_csrf_token: csrfToken, locale},
  hooks: {...colocatedHooks},
})

// Show progress bar on live navigation and form submits
topbar.config({barColors: {0: "#29d"}, shadowColor: "rgba(0, 0, 0, .3)"})
window.addEventListener("phx:page-loading-start", _info => topbar.show(300))
window.addEventListener("phx:page-loading-stop", _info => topbar.hide())

const syncBrowserTimezone = () => {
  if (!document.querySelector("#user-logout-link")) return
  if (!window.Intl?.DateTimeFormat) return

  const timezone = Intl.DateTimeFormat().resolvedOptions().timeZone
  if (!timezone || timezone === syncedTimezone) return

  fetch("/profile/timezone", {
    method: "PUT",
    headers: {
      "content-type": "application/json",
      "x-csrf-token": csrfToken,
    },
    credentials: "same-origin",
    body: JSON.stringify({timezone}),
  })
    .then(async response => {
      if (!response.ok) return

      let payload = {}
      try {
        payload = await response.json()
      } catch (_) {
        payload = {}
      }

      const appliedTimezone = payload.timezone || timezone
      syncedTimezone = appliedTimezone

      const profileTimezoneEl = document.querySelector("[data-profile-timezone-value]")
      if (!profileTimezoneEl) return

      const currentDisplayedTimezone = profileTimezoneEl.textContent?.trim() || ""
      if (currentDisplayedTimezone === appliedTimezone) return

      profileTimezoneEl.textContent = appliedTimezone

      if (window.location.pathname === "/profile") {
        window.location.reload()
      }
    })
    .catch(() => {})
}

const fallbackCopyText = text => {
  const textarea = document.createElement("textarea")
  textarea.value = text
  textarea.setAttribute("readonly", "")
  textarea.style.position = "fixed"
  textarea.style.opacity = "0"
  document.body.appendChild(textarea)
  textarea.select()

  let copied = false
  try {
    copied = document.execCommand("copy")
  } catch (_) {
    copied = false
  }

  document.body.removeChild(textarea)
  return copied
}

const copyText = text => {
  if (navigator.clipboard?.writeText) {
    return navigator.clipboard.writeText(text)
      .then(() => true)
      .catch(() => fallbackCopyText(text))
  }

  return Promise.resolve(fallbackCopyText(text))
}

const showCopyToast = message => {
  if (!message) return

  const existing = document.getElementById("copy-email-toast")
  if (existing) existing.remove()

  const toast = document.createElement("div")
  toast.id = "copy-email-toast"
  toast.setAttribute("role", "status")
  toast.setAttribute("aria-live", "polite")
  toast.className = "toast toast-bottom toast-end z-[70]"

  const alert = document.createElement("div")
  alert.className = "alert alert-success shadow-lg"

  const text = document.createElement("span")
  text.textContent = message

  alert.appendChild(text)
  toast.appendChild(alert)
  document.body.appendChild(toast)

  window.setTimeout(() => {
    toast.remove()
  }, 1500)
}

const initCopyEmailButtons = () => {
  const copiedClasses = ["border-success/50", "bg-success/10"]

  document.querySelectorAll("[data-copy-email]").forEach(button => {
    if (button.dataset.copyEmailBound === "true") return

    const email = button.dataset.copyEmailValue || ""
    if (!email) return

    const copyLabel = button.dataset.copyLabel || ""
    const copiedLabel = button.dataset.copiedLabel || copyLabel
    const copyToast = button.dataset.copyToast || copiedLabel
    const copyIcon = button.querySelector("[data-copy-icon]")
    const copiedIcon = button.querySelector("[data-copied-icon]")

    let resetTimer = null

    const setCopiedState = isCopied => {
      if (isCopied) {
        button.classList.add(...copiedClasses)
        button.setAttribute("aria-label", copiedLabel)
        button.setAttribute("title", copiedLabel)
        if (copyIcon) copyIcon.classList.add("hidden")
        if (copiedIcon) copiedIcon.classList.remove("hidden")
      } else {
        button.classList.remove(...copiedClasses)
        button.setAttribute("aria-label", copyLabel)
        button.setAttribute("title", copyLabel)
        if (copyIcon) copyIcon.classList.remove("hidden")
        if (copiedIcon) copiedIcon.classList.add("hidden")
      }
    }

    button.addEventListener("click", event => {
      event.preventDefault()

      copyText(email).then(success => {
        if (!success) return

        setCopiedState(true)
        showCopyToast(copyToast)
        if (resetTimer) window.clearTimeout(resetTimer)
        resetTimer = window.setTimeout(() => setCopiedState(false), 1300)
      })
    })

    setCopiedState(false)
    button.dataset.copyEmailBound = "true"
  })
}

const initAvatarDropzones = () => {
  const dragActiveClasses = ["border-primary", "bg-primary/5", "ring-2", "ring-primary/40", "shadow-sm"]
  const selectedClasses = ["border-success/40", "bg-success/5"]

  document.querySelectorAll("[data-avatar-dropzone]").forEach(dropzone => {
    if (dropzone.dataset.avatarBound === "true") return

    const inputId = dropzone.dataset.inputId
    const input = inputId ? document.getElementById(inputId) : null
    if (!input) return

    const fileNameEl = dropzone.querySelector("[data-avatar-filename]")
    const hintEl = dropzone.querySelector("[data-avatar-hint]")
    const emptyText = dropzone.dataset.emptyText || ""
    const selectedPrefix = dropzone.dataset.selectedPrefix || ""
    const hintIdle = dropzone.dataset.hintIdle || ""
    const hintActive = dropzone.dataset.hintActive || hintIdle

    let dragDepth = 0

    const setHint = text => {
      if (hintEl) hintEl.textContent = text
    }

    const setSelectedState = file => {
      if (file) {
        if (fileNameEl) fileNameEl.textContent = `${selectedPrefix} ${file.name}`
        dropzone.classList.add(...selectedClasses)
      } else {
        if (fileNameEl) fileNameEl.textContent = emptyText
        dropzone.classList.remove(...selectedClasses)
      }
    }

    const enterDragState = () => {
      dropzone.classList.add(...dragActiveClasses)
      setHint(hintActive)
    }

    const leaveDragState = () => {
      dropzone.classList.remove(...dragActiveClasses)
      setHint(hintIdle)
    }

    const stopDragDefaults = event => {
      event.preventDefault()
      event.stopPropagation()
    }

    dropzone.addEventListener("dragenter", event => {
      stopDragDefaults(event)
      dragDepth += 1
      enterDragState()
    })

    dropzone.addEventListener("dragover", event => {
      stopDragDefaults(event)
      enterDragState()
    })

    dropzone.addEventListener("dragleave", event => {
      stopDragDefaults(event)
      dragDepth = Math.max(dragDepth - 1, 0)
      if (dragDepth === 0) leaveDragState()
    })

    dropzone.addEventListener("drop", event => {
      stopDragDefaults(event)
      dragDepth = 0
      leaveDragState()

      const droppedFile = event.dataTransfer?.files?.[0]
      if (!droppedFile) return

      if (typeof DataTransfer !== "undefined") {
        const transfer = new DataTransfer()
        transfer.items.add(droppedFile)
        input.files = transfer.files
      }

      setSelectedState(droppedFile)
      input.dispatchEvent(new Event("change", {bubbles: true}))
    })

    input.addEventListener("change", () => {
      setSelectedState(input.files?.[0] || null)
    })

    setSelectedState(input.files?.[0] || null)
    setHint(hintIdle)
    dropzone.dataset.avatarBound = "true"
  })
}

window.addEventListener("phx:page-loading-stop", _info => syncBrowserTimezone())
syncBrowserTimezone()
window.addEventListener("phx:page-loading-stop", _info => initCopyEmailButtons())
initCopyEmailButtons()
window.addEventListener("phx:page-loading-stop", _info => initAvatarDropzones())
initAvatarDropzones()

// connect if there are any LiveViews on the page
liveSocket.connect()

// expose liveSocket on window for web console debug logs and latency simulation:
// >> liveSocket.enableDebug()
// >> liveSocket.enableLatencySim(1000)  // enabled for duration of browser session
// >> liveSocket.disableLatencySim()
window.liveSocket = liveSocket

// The lines below enable quality of life phoenix_live_reload
// development features:
//
//     1. stream server logs to the browser console
//     2. click on elements to jump to their definitions in your code editor
//
if (process.env.NODE_ENV === "development") {
  window.addEventListener("phx:live_reload:attached", ({detail: reloader}) => {
    // Enable server log streaming to client.
    // Disable with reloader.disableServerLogs()
    reloader.enableServerLogs()

    // Open configured PLUG_EDITOR at file:line of the clicked element's HEEx component
    //
    //   * click with "c" key pressed to open at caller location
    //   * click with "d" key pressed to open at function component definition location
    let keyDown
    window.addEventListener("keydown", e => keyDown = e.key)
    window.addEventListener("keyup", _e => keyDown = null)
    window.addEventListener("click", e => {
      if(keyDown === "c"){
        e.preventDefault()
        e.stopImmediatePropagation()
        reloader.openEditorAtCaller(e.target)
      } else if(keyDown === "d"){
        e.preventDefault()
        e.stopImmediatePropagation()
        reloader.openEditorAtDef(e.target)
      }
    }, true)

    window.liveReloader = reloader
  })
}
