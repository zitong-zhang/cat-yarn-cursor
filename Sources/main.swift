import AppKit

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = Application()
app.delegate = delegate
app.run()
