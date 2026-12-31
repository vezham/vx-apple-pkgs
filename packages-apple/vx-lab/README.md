# VxLab

Reusable macOS UI testing tools for a dedicated development app. Select the `VxLab` Swift package product in the lab target only. The library compiles its interfaces only on macOS with `DEBUG`. Use a separate bundle identifier and sample data.

## Add a local control endpoint

Create the controller on the main actor and retain it while the app runs. Choose a free loopback port for each lab.

```swift
#if DEBUG && os(macOS)
import VxLab

@MainActor
final class NotesLab {
    let server = LabHTTPServer.control(port: 47950, appName: "Notes Lab", routes: ["GET /state"]) { request in
        guard request.method == "GET", request.path == "/state" else {
            return .error("Unknown test command", status: 404)
        }
        return .json(["documents": 3])
    }

    func start() { server.start() }
    func stop() { server.stop() }
}
#endif
```

`GET /health` lists the built-in routes plus those supplied by the app. Coordinates are points from the window’s top left. `GET /window` reports the window ID and scale. `GET /tree` and `/find` expose in-process AppKit accessibility data. Use `POST /click`, `/press`, `/hover`, `/drag`, `/scroll`, `/type` and `/key` to drive a window. Input goes to the lab app. Use a separate `LabHTTPServer(port:handler:)` for local HTML fixtures.

Keep the controller off production targets. It checks the loopback host and web origin. Other processes on the same Mac can issue commands, so keep secrets out of test responses and stop the server when finished.

## Window capture

The standalone package includes the `vx-lab-record` Debug executable. Use the terminal’s Screen Recording permission. From the `packages-apple/vx-lab` directory, replace `WINDOW_ID` with the number returned by `GET /window`.

```sh
swift run vx-lab-record shot WINDOW_ID out.png
swift run vx-lab-record WINDOW_ID 5 out.mov 30
```

A still includes the app's visible menus on the chosen display. A movie follows only the requested window. Use a new output filename for each recording.
