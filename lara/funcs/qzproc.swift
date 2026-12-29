//
//  qzproc.swift
//  轻舟视界 —— 进程表读取（sysctl KERN_PROC_ALL）
//

import Foundation
import Darwin

struct QZProcEntry: Identifiable, Hashable {
    let pid: Int32
    let name: String
    var id: Int32 { pid }
}

/// 读取当前进程表。沙盒里可能被系统过滤，返回空数组时直接提示即可。
func qzListProcesses() -> [QZProcEntry] {
    var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_ALL, 0]
    var size = 0
    guard sysctl(&mib, u_int(mib.count), nil, &size, nil, 0) == 0, size > 0 else { return [] }

    let stride = MemoryLayout<kinfo_proc>.stride
    let count = size / stride
    guard count > 0 else { return [] }

    var buffer = [kinfo_proc](repeating: kinfo_proc(), count: count)
    guard sysctl(&mib, u_int(mib.count), &buffer, &size, nil, 0) == 0 else { return [] }

    let actual = min(count, size / stride)
    var out: [QZProcEntry] = []
    out.reserveCapacity(actual)

    for i in 0..<actual {
        let kp = buffer[i]
        let pid = kp.kp_proc.p_pid
        if pid <= 0 { continue }
        let commSize = MemoryLayout.size(ofValue: kp.kp_proc.p_comm)
        var name = ""
        withUnsafePointer(to: kp.kp_proc.p_comm) { ptr in
            ptr.withMemoryRebound(to: CChar.self, capacity: commSize) { cs in
                name = String(cString: cs)
            }
        }
        out.append(QZProcEntry(pid: pid, name: name))
    }
    return out
}

/// 读一条字符串型 sysctl（hw.machine / kern.osversion …）。
func qzSysctlString(_ name: String) -> String {
    var size = 0
    guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return "" }
    var buf = [CChar](repeating: 0, count: size)
    guard sysctlbyname(name, &buf, &size, nil, 0) == 0 else { return "" }
    return String(cString: buf)
}
