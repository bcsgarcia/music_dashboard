
import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate, FlutterStreamHandler {
  private var eventSink: FlutterEventSink?
  private var pollingTimer: Timer?
  
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationDidFinishLaunching(_ notification: Notification) {
    let controller: FlutterViewController = mainFlutterWindow?.contentViewController as! FlutterViewController
    
    let eventChannel = FlutterEventChannel(name: "com.example.media_dashboard/media_events",
                                          binaryMessenger: controller.engine.binaryMessenger)
    eventChannel.setStreamHandler(self)
    
    let methodChannel = FlutterMethodChannel(name: "com.example.media_dashboard/media_methods",
                                             binaryMessenger: controller.engine.binaryMessenger)
    methodChannel.setMethodCallHandler { [weak self] (call, result) in
        if call.method == "refresh" {
            self?.pollMediaInfo()
            result(nil)
        } else {
            result(FlutterMethodNotImplemented)
        }
    }
    
    super.applicationDidFinishLaunching(notification)
  }

  // MARK: - FlutterStreamHandler
  
  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    self.eventSink = events
    startPolling()
    return nil
  }
  
  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    self.eventSink = nil
    stopPolling()
    return nil
  }
  
  // MARK: - Polling
  
  func startPolling() {
      stopPolling()
      // Poll every 2 seconds
      pollingTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
          self?.pollMediaInfo()
      }
      // Trigger immediately
      pollMediaInfo()
  }
  
  func stopPolling() {
      pollingTimer?.invalidate()
      pollingTimer = nil
  }
  
  func pollMediaInfo() {
      // 1. Try Chrome with JS Injection (Priority)
      // JS Script to get Title|Subtitle|Artwork
      // JS Script to get Title|Artist|Album|Artwork via MediaSession API
      let jsCode = """
      (function() {
          if (navigator.mediaSession && navigator.mediaSession.metadata) {
              var m = navigator.mediaSession.metadata;
              var artwork = '';
              if (m.artwork && m.artwork.length > 0) {
                  artwork = m.artwork[m.artwork.length-1].src;
              }
              return m.title + '|' + m.artist + '|' + (m.album || '') + '|' + artwork;
          }
          return '';
      })();
      """
      
      if let chromeData = runAppleScript(source: """
          tell application "Google Chrome"
              repeat with w in windows
                  repeat with t in tabs of w
                      if title of t contains "YouTube Music" then
                          return execute t javascript "\(jsCode)"
                      end if
                  end repeat
              end repeat
          end tell
      """) {
          // Check if JS returned valid data (not empty)
           let parts = chromeData.components(separatedBy: "|")
           if parts.count >= 1 && !parts[0].isEmpty {
               processScriptResult("ChromeJS|" + chromeData)
               return
           }
      }
      
      // 2. Try Chrome with Window Title (Fallback)
      if let chromeTitle = runAppleScript(source: """
          tell application "Google Chrome"
              repeat with w in windows
                  repeat with t in tabs of w
                      set tTitle to title of t
                      if tTitle contains "YouTube Music" then
                           return "Chrome|" & tTitle
                      end if
                  end repeat
              end repeat
          end tell
      """) {
          processScriptResult(chromeTitle)
          return
      }
      
      // 3. Try Spotify
      if let spotifyInfo = runAppleScript(source: """
          tell application "Spotify"
              if player state is playing then
                  return "Spotify|" & name of current track & "|" & artist of current track & "|" & album of current track & "|" & artwork url of current track
              end if
          end tell
      """) {
          processScriptResult(spotifyInfo)
          return
      }
      
      // 4. Try Music
      if let musicInfo = runAppleScript(source: """
          tell application "Music"
              if player state is playing then
                  return "Music|" & name of current track & "|" & artist of current track & "|" & album of current track
              end if
          end tell
      """) {
          processScriptResult(musicInfo)
          return
      }
  }

  func runAppleScript(source: String) -> String? {
      var error: NSDictionary?
      if let scriptObject = NSAppleScript(source: source) {
          let output: NSAppleEventDescriptor = scriptObject.executeAndReturnError(&error)
          if let resultFunc = output.stringValue {
              return resultFunc
          } else if let err = error {
              print("DEBUG: AppleScript Error: \(err)")
          }
      }
      return nil
  }
  
  func processScriptResult(_ result: String) {
      print("DEBUG: Processing result: \(result)")
      
      var data: [String: Any] = [:]
      // Pass the raw result to Flutter so nothing is hidden
      data["raw_response"] = result
      
      let parts = result.components(separatedBy: "|")
      
      if parts.count >= 1 {
          let source = parts[0]
          data["source"] = source
          
          if source == "ChromeJS" {
              // Format: ChromeJS|Title|Artist|Album|ArtworkUrl
              if parts.count >= 5 {
                  data["title"] = parts[1]
                  data["artist"] = parts[2]
                  data["album"] = parts[3]
                  data["artwork_url"] = parts[4]
              } else if parts.count >= 3 {
                   // Partial data
                   data["title"] = parts[1]
                   data["artist"] = parts[2]
              }
          } else if source == "Chrome" {
              // Fallback Format: Chrome|Window Title
              if parts.count >= 2 {
                  let windowTitle = parts[1]
                  data["rawTitle"] = windowTitle
                  // Remove " - YouTube Music"
                   var cleanTitle = windowTitle.replacingOccurrences(of: " - YouTube Music", with: "")
                   let titleParts = cleanTitle.components(separatedBy: " - ")
                   if titleParts.count >= 2 {
                       data["title"] = titleParts[0]
                       data["artist"] = titleParts[1]
                   } else {
                       data["title"] = cleanTitle
                       data["artist"] = "YouTube Music"
                   }
                   data["album"] = "YouTube Music"
              }
          } else if source == "Spotify" {
              // Format: Spotify|Title|Artist|Album|ArtworkUrl
              if parts.count >= 5 {
                  data["title"] = parts[1]
                  data["artist"] = parts[2]
                  data["album"] = parts[3]
                  data["artwork_url"] = parts[4]
              } else if parts.count >= 4 {
                   data["title"] = parts[1]
                   data["artist"] = parts[2]
                   data["album"] = parts[3]
              }
          } else if source == "Music" {
              // Format: Music|Title|Artist|Album
              // Music app doesn't easily give artwork URL via AppleScript
              if parts.count >= 4 {
                  data["title"] = parts[1]
                  data["artist"] = parts[2]
                  data["album"] = parts[3]
              }
          }
      }
      
      if let sink = self.eventSink {
          sink(data)
      }
  }
}
