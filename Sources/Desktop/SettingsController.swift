import AppKit

final class SettingsController: NSViewController {
    static let panelSize = NSSize(width: 400, height: 566)
    var onChange: ((Appearance) -> Void)?
    var onQuit: (() -> Void)?
    private(set) var settings: Appearance
    let stage = PlayView(frame: CGRect(x: 20, y: 54, width: 360, height: 148))
    private var catButtons = [ArtButton]()
    private var ballButtons = [ArtButton]()
    private var sizeButtons = [ArtButton]()
    private var modes = [ArtButton]()
    private let coatName = NSTextField(labelWithString: "")
    private let ballName = NSTextField(labelWithString: "")
    private let tip = NSTextField(labelWithString: "")
    private let visibility = NSSwitch()
    private let playful = NSSwitch()
    private let login = NSSwitch()
    private let loginItem: LoginItem
    private var helpPage: PaperView?

    init(_ value: Appearance, loginItem: LoginItem = .current) {
        settings = value
        self.loginItem = loginItem
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func loadView() {
        view = PaperView(frame: CGRect(origin: .zero, size: Self.panelSize))
        preferredContentSize = Self.panelSize
        let logo = NSImageView(frame: CGRect(x: 14, y: 6, width: 42, height: 42))
        logo.image = NSApp.applicationIconImage
        view.addSubview(logo)
        label("毛球与猫", 59, 15, 85, 17, .bold)
        label("YarnCat", 136, 17, 86, 13, .medium, .noteInk)
        label("桌面显示", 256, 17, 62, 13, .medium, .titleInk)
        addSwitch(visibility, 342, 15, #selector(toggleVisibility), label: "桌面显示")
        view.addSubview(stage)
        let demos = Demo.allCases
        for (i, mode) in demos.enumerated() {
            let button = ArtButton(
                .word(mode.rawValue), label: "预览" + mode.rawValue,
                frame: CGRect(x: 20 + i * 61, y: 209, width: 55, height: 28)
            ) { [weak self] in
                self?.stage.select(mode)
                self?.updateUI()
            }
            button.toolTip = mode.help
            view.addSubview(button)
            modes.append(button)
        }
        field(tip, "", 20, 241, 360, 12, .regular, .noteInk)
        tip.alignment = .center
        divider(268)
        label("猫咪", 20, 280, 43, 14, .semibold)
        field(coatName, "", 62, 280, 130, 13, .medium, .noteInk)
        let random = ArtButton(
            .link("dice", "随机搭配"), label: "随机搭配",
            frame: CGRect(x: 292, y: 276, width: 94, height: 29)
        ) { [weak self] in
            self?.shuffle()
        }
        view.addSubview(random)
        for (i, coat) in Coat.allCases.enumerated() {
            let button = ArtButton(
                .cat(coat), label: "猫咪 " + coat.title,
                frame: CGRect(x: 19 + i * 53, y: 306, width: 44, height: 43)
            ) { [weak self] in
                self?.change { $0.coat = coat }
            }
            button.toolTip = coat.title
            view.addSubview(button)
            catButtons.append(button)
        }
        label("毛球", 20, 357, 43, 14, .semibold)
        field(ballName, "", 62, 357, 150, 13, .medium, .noteInk)
        for (i, yarn) in Yarn.allCases.enumerated() {
            let button = ArtButton(
                .yarn(yarn), label: "毛球 " + yarn.title,
                frame: CGRect(x: 19 + i * 53, y: 383, width: 44, height: 38)
            ) { [weak self] in
                self?.change { $0.yarn = yarn }
            }
            button.toolTip = yarn.title
            view.addSubview(button)
            ballButtons.append(button)
        }
        label("大小", 20, 438, 60, 14, .semibold)
        for (i, size) in PetSize.allCases.enumerated() {
            let button = ArtButton(
                .word(size.title), label: size.title,
                frame: CGRect(x: 83 + i * 75, y: 432, width: 71, height: 31)
            ) { [weak self] in
                self?.change { $0.size = size }
            }
            view.addSubview(button)
            sizeButtons.append(button)
        }
        divider(474)
        label("互动彩蛋", 20, 488, 94, 13, .medium)
        addSwitch(playful, 137, 486, #selector(togglePlay), label: "互动彩蛋")
        playful.toolTip = "左右摇动触发撒娇和晕倒，中键触发喵喵"
        label("登录时启动", 217, 488, 124, 13, .medium)
        if loginItem.state != nil {
            addSwitch(login, 342, 486, #selector(toggleLogin), label: "登录时启动")
        } else {
            let button = ArtButton(
                .link("gearshape", "设置…"), label: "设置登录时启动",
                frame: CGRect(x: 307, y: 483, width: 77, height: 29)
            ) { [weak self] in self?.toggleLogin() }
            button.toolTip = "在系统偏好设置的“用户与群组”中添加或移除登录项"
            view.addSubview(button)
        }
        divider(521)
        let how = ArtButton(
            .link("questionmark.circle", "玩法说明"), label: "玩法说明",
            frame: CGRect(x: 12, y: 527, width: 92, height: 31)
        ) { [weak self] in self?.showHelp() }
        view.addSubview(how)
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        let name = label("YarnCat  " + version, 129, 533, 142, 11.5, .regular, .noteInk)
        name.alignment = .center
        let quit = ArtButton(
            .link("power", "退出"), label: "退出毛球与猫",
            frame: CGRect(x: 322, y: 527, width: 66, height: 31)
        ) { [weak self] in self?.onQuit?() }
        view.addSubview(quit)
        updateUI()
    }

    override func viewWillAppear() {
        super.viewWillAppear()
        updateUI()
        stage.start()
    }

    override func viewDidDisappear() {
        super.viewDidDisappear()
        stage.stop()
        dismissHelp()
    }

    func sync(_ value: Appearance) {
        settings = value
        if isViewLoaded { updateUI() }
    }

    private func change(_ write: (inout Appearance) -> Void) {
        write(&settings)
        updateUI()
        onChange?(settings)
    }

    private func updateUI() {
        stage.settings = settings
        coatName.stringValue = settings.coat.title
        ballName.stringValue = settings.yarn.title
        tip.stringValue = stage.demo.help
        for (button, value) in zip(catButtons, Coat.allCases) { button.chosen = settings.coat == value }
        for (button, value) in zip(ballButtons, Yarn.allCases) { button.chosen = settings.yarn == value }
        for (button, value) in zip(sizeButtons, PetSize.allCases) { button.chosen = settings.size == value }
        for (button, mode) in zip(modes, Demo.allCases) {
            button.chosen = stage.demo == mode
            button.isEnabled = settings.playful || ![.hearts, .meow].contains(mode)
        }
        visibility.state = settings.visible ? .on : .off
        playful.state = settings.playful ? .on : .off
        if let state = loginItem.state { login.state = state() }
    }

    @objc private func toggleVisibility() { change { $0.visible.toggle() } }
    @objc private func togglePlay() { change { $0.playful.toggle() } }

    @objc private func toggleLogin() {
        do {
            try loginItem.change()
        } catch {
            let alert = NSAlert()
            alert.messageText = "暂时无法更改登录项"
            alert.informativeText = "请先把毛球与猫拖进“应用程序”，再从那里打开。\n\n" + error.localizedDescription
            alert.runModal()
        }
        updateUI()
    }

    private func shuffle() {
        let coat = Coat.allCases.filter { $0 != settings.coat }.randomElement()!
        let yarn = Yarn.allCases.filter { $0 != settings.yarn }.randomElement()!
        change {
            $0.coat = coat; $0.yarn = yarn
        }
    }

    private func addSwitch(_ control: NSSwitch, _ x: CGFloat, _ y: CGFloat, _ action: Selector, label: String) {
        control.controlSize = .regular
        control.sizeToFit()
        control.setFrameOrigin(pt(x + 38 - control.frame.width, y + (24 - control.frame.height) / 2))
        control.target = self
        control.action = action
        control.setAccessibilityLabel(label)
        view.addSubview(control)
    }

    private func divider(_ y: CGFloat) {
        view.addSubview(RuleView(frame: CGRect(x: 20, y: y, width: 360, height: 1)))
    }

    private func field(
        _ f: NSTextField, _ name: String, _ x: CGFloat, _ y: CGFloat, _ width: CGFloat,
        _ size: CGFloat, _ weight: NSFont.Weight, _ color: NSColor, parent: NSView? = nil
    ) {
        f.stringValue = name
        f.textColor = color
        f.font = .systemFont(ofSize: size, weight: weight)
        f.frame = CGRect(x: x, y: y, width: width, height: ceil(size * 1.45) + 1)
        (parent ?? view).addSubview(f)
    }

    @discardableResult
    private func label(
        _ name: String, _ x: CGFloat, _ y: CGFloat, _ width: CGFloat,
        _ size: CGFloat = 13, _ weight: NSFont.Weight = .regular,
        _ color: NSColor = .titleInk, parent: NSView? = nil
    ) -> NSTextField {
        let f = NSTextField(labelWithString: "")
        field(f, name, x, y, width, size, weight, color, parent: parent)
        return f
    }

    private func dismissHelp() {
        guard let helpPage else { return }
        helpPage.removeFromSuperview()
        self.helpPage = nil
        for item in view.subviews { item.isHidden = false }
    }

    private func showHelp() {
        guard helpPage == nil else { return }
        let page = PaperView(frame: view.bounds)
        view.window?.makeFirstResponder(nil)
        for item in view.subviews { item.isHidden = true }
        view.addSubview(page)
        stage.stop()
        helpPage = page
        let back = ArtButton(
            .link("chevron.left", "返回"), label: "返回设置",
            frame: CGRect(x: 10, y: 14, width: 70, height: 31)
        ) { [weak self] in
            self?.dismissHelp()
            self?.stage.start()
        }
        page.addSubview(back)
        label("怎么玩", 166, 18, 100, 17, .bold, parent: page)
        label("把鼠标移进小房间，就能直接逗猫。", 25, 65, 355, 14, .semibold, .paprika, parent: page)
        label("在桌面上，毛球中心对准点击点，系统指针仍可见。", 25, 90, 355, 12.5, .regular, .noteInk, parent: page)
        for (i, mode) in Demo.allCases.enumerated() {
            let y = CGFloat(139 + 51 * i)
            page.addSubview(RuleView(frame: CGRect(x: 25, y: y - 14, width: 350, height: 1)))
            label(mode.rawValue, 25, y, 55, 14, .semibold, .titleInk, parent: page)
            label(mode.help, 84, y + 1, 292, 13, .regular, .noteInk, parent: page)
        }
        label("“互动彩蛋”控制撒娇、晕倒和喵喵。所有动画均无声。", 25, 452, 354, 12.5, .regular, .noteInk, parent: page)
        label("点菜单栏的猫头调配色，右键可以快速隐藏或退出。", 25, 480, 354, 12.5, .regular, .noteInk, parent: page)
        label("找不到猫头时，再打开一次应用即可调出设置。", 25, 508, 354, 12.5, .regular, .noteInk, parent: page)
    }
}
