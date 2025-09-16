const std = @import("std");
const win = std.os.windows;
const w = std.unicode.utf8ToUtf16LeStringLiteral;

const name_application = w("C:\\Windows\\System32\\notepad.exe");
const name_kernel32 = w("Kernel32.dll");
const name_dll = w("foo.dll");

extern "kernel32" fn CreateRemoteThread(
    hProcess: win.HANDLE,
    lpThreadAttributes: ?*win.SECURITY_ATTRIBUTES,
    dwStackSize: win.DWORD,
    lpStartAddress: *win.LPTHREAD_START_ROUTINE,
    lpParameter: ?*anyopaque,
    dwCreationFlags: win.CreateProcessFlags,
    lpThreadId: ?*win.HANDLE,
) callconv(.winapi) ?win.HANDLE;

extern "kernel32" fn VirtualAllocEx(
    hProcess: win.HANDLE,
    lpAddress: ?win.LPVOID,
    dwSize: win.SIZE_T,
    flAllocationType: win.DWORD,
    flProtect: win.DWORD,
) callconv(.winapi) ?win.LPVOID;

extern "kernel32" fn VirtualFreeEx(
    hProcess: win.HANDLE,
    lpAddress: win.LPVOID,
    dwSize: win.SIZE_T,
    dwFreeType: win.DWORD,
) callconv(.winapi) win.BOOL;

extern "kernel32" fn ResumeThread(hThread: win.HANDLE) callconv(.winapi) void;

pub fn main() !void {
    var info_startup = std.mem.zeroes(win.STARTUPINFOW);
    var info_process = std.mem.zeroes(win.PROCESS_INFORMATION);

    win.CreateProcessW(
        name_application,
        null,
        null,
        null,
        0,
        .{ .create_suspended = true },
        null,
        null,
        &info_startup,
        &info_process,
    ) catch return std.log.err("Failed to create process.", .{});

    const module_kernel32 = win.kernel32.GetModuleHandleW(name_kernel32) orelse {
        return std.log.err("Failed to get kernel32.dll.", .{});
    };

    const ptr_loadlibraryw = win.kernel32.GetProcAddress(
        module_kernel32,
        "LoadLibraryW",
    ) orelse return std.log.err("Failed to GetProcAddress.", .{});

    const ptr_allocated = VirtualAllocEx(
        info_process.hProcess,
        null,
        name_dll.len,
        win.MEM_COMMIT | win.MEM_RESERVE,
        win.PAGE_READWRITE,
    ) orelse return std.log.err("Failed to allocated memory.", .{});

    defer _ = VirtualFreeEx(
        info_process.hProcess,
        ptr_allocated,
        0,
        win.MEM_RELEASE,
    );

    _ = win.WriteProcessMemory(
        info_process.hProcess,
        ptr_allocated,
        @ptrCast(name_dll),
    ) catch return std.log.err("Failed to write to memory.", .{});

    const thread = CreateRemoteThread(
        info_process.hProcess,
        null,
        0,
        @ptrCast(@alignCast(ptr_loadlibraryw)),
        ptr_allocated,
        .{},
        null,
    ) orelse return std.log.err("Failed to create remote thread.", .{});

    try win.WaitForSingleObject(thread, win.INFINITE);

    ResumeThread(info_process.hThread);
}
