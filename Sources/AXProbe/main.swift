// AXProbe — thin CLI front-end over HivebarCore's ProbeRunner.
//
// Usage:
//   AXProbe --dump          list every menu bar item found via AX
//   AXProbe --push-test     create a giant status item briefly, then remove it
//   AXProbe --trust         prompt the user to grant Accessibility

import AppKit
import HivebarCore

// Ensure an NSApplication instance exists so NSStatusItem works.
_ = NSApplication.shared

let args = CommandLine.arguments
let cmd = args.count > 1 ? args[1] : "--dump"

func runOnMain(_ block: @escaping () -> Void) {
    if Thread.isMainThread {
        block()
    } else {
        DispatchQueue.main.sync(execute: block)
    }
}

switch cmd {
case "--dump":
    if !AXClient.isTrusted {
        print("NOT TRUSTED — Accessibility permission missing.")
        print("Run: AXProbe --trust  (or enable in System Settings → Privacy & Security → Accessibility)")
        exit(2)
    }
    for line in ProbeRunner.dumpLines() {
        print(line)
    }

case "--push-test":
    if !AXClient.isTrusted {
        print("NOT TRUSTED — run AXProbe --trust first.")
        exit(2)
    }
    var report: ProbeRunner.Report?
    runOnMain {
        report = ProbeRunner.runPushTest()
    }
    guard let report else { exit(1) }
    for line in report.lines {
        print(line)
    }
    print("\n=== VERDICT ===")
    print("AX enumeration: \(report.enumerationVerdict)")
    print(report.lines.last ?? "INCONCLUSIVE")

case "--trust":
    print("Requesting Accessibility permission…")
    if AXClient.promptForTrust() {
        print("Trusted. Run AXProbe --dump")
    } else {
        print("Not trusted yet. Enable manually in")
        print("System Settings → Privacy & Security → Accessibility")
        exit(1)
    }

default:
    print("Usage: AXProbe [--dump | --push-test | --trust]")
    exit(1)
}
