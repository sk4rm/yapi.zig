const std = @import("std");
const win = std.os.windows;
const w = std.unicode.utf8ToUtf16LeStringLiteral;

const DLL_PROCESS_ATTACH: win.DWORD = 1;

extern "user32" fn MessageBoxW(hWnd: ?win.HWND, lpText: ?win.LPCWSTR, lpCaption: ?win.LPCWSTR, uType: win.UINT) callconv(.winapi) i32;

fn onAttach() !void {
    _ = MessageBoxW(null, w("Success!"), w("YAPI"), 0);
}

pub export fn DllMain(_: win.HINSTANCE, fdwReason: win.DWORD, _: win.LPVOID) callconv(.winapi) win.BOOL {
    if (fdwReason == DLL_PROCESS_ATTACH) {
        var thread = std.Thread.spawn(.{}, onAttach, .{}) catch return win.FALSE;
        thread.detach();
    }
    return win.TRUE;
}
