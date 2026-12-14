#![windows_subsystem = "windows"]

use std::process::ExitCode;
use windows::{
    core::{w, Error, HSTRING, Result},
    Win32::{
        Foundation::{HINSTANCE, HWND, LPARAM, LRESULT, RECT, WPARAM},
        Graphics::Gdi::{GetSysColorBrush, COLOR_WINDOW},
        System::LibraryLoader::GetModuleHandleW,
        UI::WindowsAndMessaging::*,
    },
};

unsafe fn anchor_window(window: HWND) -> Result<()> {
    if IsIconic(window).as_bool() || IsZoomed(window).as_bool() {
        return Ok(());
    }
    let mut area = RECT::default();
    SystemParametersInfoW(
        SPI_GETWORKAREA,
        0,
        Some((&mut area as *mut RECT).cast()),
        SYSTEM_PARAMETERS_INFO_UPDATE_FLAGS(0),
    )?;
    let mut bounds = RECT::default();
    GetWindowRect(window, &mut bounds)?;
    let width = bounds.right - bounds.left;
    let height = bounds.bottom - bounds.top;
    let margin = 16;
    SetWindowPos(
        window,
        None,
        (area.right - width - margin).max(area.left),
        (area.bottom - height - margin).max(area.top),
        0,
        0,
        SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE,
    )
}

unsafe extern "system" fn window_proc(
    window: HWND,
    message: u32,
    wparam: WPARAM,
    lparam: LPARAM,
) -> LRESULT {
    match message {
        WM_DESTROY => {
            PostQuitMessage(0);
            return LRESULT(0);
        }
        WM_SETTINGCHANGE | WM_DISPLAYCHANGE | WM_EXITSIZEMOVE => {
            let _ = anchor_window(window);
        }
        WM_SIZE if wparam.0 == SIZE_RESTORED as usize => {
            let _ = anchor_window(window);
        }
        _ => {}
    }
    DefWindowProcW(window, message, wparam, lparam)
}

unsafe fn run() -> Result<()> {
    let instance = HINSTANCE(GetModuleHandleW(None)?.0);
    let class_name = w!("AnchorTodo.Window");
    let class = WNDCLASSW {
        hInstance: instance,
        lpfnWndProc: Some(window_proc),
        lpszClassName: class_name,
        hCursor: LoadCursorW(None, IDC_ARROW)?,
        hbrBackground: GetSysColorBrush(COLOR_WINDOW),
        ..Default::default()
    };
    if RegisterClassW(&class) == 0 {
        return Err(Error::from_win32());
    }

    let window = CreateWindowExW(
        WINDOW_EX_STYLE(0),
        class_name,
        w!("AnchorTodo"),
        WS_OVERLAPPEDWINDOW,
        CW_USEDEFAULT,
        CW_USEDEFAULT,
        240,
        200,
        None,
        None,
        instance,
        None,
    )?;
    if let Err(error) = anchor_window(window) {
        let _ = DestroyWindow(window);
        return Err(error);
    }
    let _ = ShowWindow(window, SW_SHOWNORMAL);

    let mut message = MSG::default();
    loop {
        match GetMessageW(&mut message, None, 0, 0).0 {
            -1 => {
                let error = Error::from_win32();
                let _ = DestroyWindow(window);
                return Err(error);
            }
            0 => return Ok(()),
            _ => {
                let _ = TranslateMessage(&message);
                DispatchMessageW(&message);
            }
        }
    }
}

fn main() -> ExitCode {
    unsafe {
        match run() {
            Ok(()) => ExitCode::SUCCESS,
            Err(error) => {
                let text = HSTRING::from(format!("AnchorTodo を起動・実行できません。\n\n{error}"));
                let _ = MessageBoxW(None, &text, w!("AnchorTodo"), MB_OK | MB_ICONERROR);
                ExitCode::FAILURE
            }
        }
    }
}
