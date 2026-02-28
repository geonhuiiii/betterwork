import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()

    // 앱 창 크기: 폰 비율 (400 x 820)
    let windowWidth: CGFloat = 420
    let windowHeight: CGFloat = 860

    // 화면 중앙에 배치
    if let screen = NSScreen.main {
      let screenFrame = screen.visibleFrame
      let x = screenFrame.midX - windowWidth / 2
      let y = screenFrame.midY - windowHeight / 2
      self.setFrame(NSRect(x: x, y: y, width: windowWidth, height: windowHeight), display: true)
    } else {
      self.setFrame(NSRect(x: 200, y: 200, width: windowWidth, height: windowHeight), display: true)
    }

    self.contentViewController = flutterViewController
    self.minSize = NSSize(width: 380, height: 700)
    self.maxSize = NSSize(width: 600, height: 1100)
    self.title = "일 배워요"

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
