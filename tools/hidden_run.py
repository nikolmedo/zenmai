"""Run a program on a separate, invisible Windows desktop, so its windows never reach the user's screen."""
import ctypes
import msvcrt
import subprocess
import sys
from ctypes import wintypes

DESKTOP = "karakuri_dev"
GENERIC_ALL = 0x10000000
STARTF_USESTDHANDLES = 0x100
INFINITE = 0xFFFFFFFF
CREATE_SUSPENDED = 0x4
JOB_KILL_ON_CLOSE = 0x2000
JOB_EXTENDED_LIMITS = 9


class StartupInfo(ctypes.Structure):
    _fields_ = (
        [("cb", wintypes.DWORD), ("reserved", wintypes.LPWSTR), ("desktop", wintypes.LPWSTR), ("title", wintypes.LPWSTR)]
        + [(name, wintypes.DWORD) for name in ("x", "y", "w", "h", "cw", "ch", "fill", "flags")]
        + [("show", wintypes.WORD), ("cb2", wintypes.WORD), ("reserved2", ctypes.c_void_p),
           ("stdin", wintypes.HANDLE), ("stdout", wintypes.HANDLE), ("stderr", wintypes.HANDLE)]
    )


class ProcessInfo(ctypes.Structure):
    _fields_ = [("process", wintypes.HANDLE), ("thread", wintypes.HANDLE), ("pid", wintypes.DWORD), ("tid", wintypes.DWORD)]


class JobLimits(ctypes.Structure):
    _fields_ = [("process_time", ctypes.c_int64), ("job_time", ctypes.c_int64), ("flags", wintypes.DWORD),
                ("min_ws", ctypes.c_size_t), ("max_ws", ctypes.c_size_t), ("active", wintypes.DWORD),
                ("affinity", ctypes.c_size_t), ("priority", wintypes.DWORD), ("scheduling", wintypes.DWORD),
                ("io", ctypes.c_uint64 * 6), ("memory", ctypes.c_size_t * 4)]


def main() -> int:
    user32 = ctypes.WinDLL("user32", use_last_error=True)
    kernel32 = ctypes.WinDLL("kernel32", use_last_error=True)
    user32.CreateDesktopW.restype = wintypes.HANDLE
    user32.CreateDesktopW.argtypes = [wintypes.LPCWSTR, ctypes.c_void_p, ctypes.c_void_p,
                                      wintypes.DWORD, wintypes.DWORD, ctypes.c_void_p]
    kernel32.CreateJobObjectW.restype = wintypes.HANDLE
    kernel32.SetHandleInformation.argtypes = [wintypes.HANDLE, wintypes.DWORD, wintypes.DWORD]
    kernel32.SetInformationJobObject.argtypes = [wintypes.HANDLE, ctypes.c_int, ctypes.c_void_p, wintypes.DWORD]
    kernel32.AssignProcessToJobObject.argtypes = [wintypes.HANDLE, wintypes.HANDLE]
    kernel32.ResumeThread.argtypes = [wintypes.HANDLE]
    kernel32.WaitForSingleObject.argtypes = [wintypes.HANDLE, wintypes.DWORD]
    kernel32.GetExitCodeProcess.argtypes = [wintypes.HANDLE, ctypes.POINTER(wintypes.DWORD)]

    if not user32.CreateDesktopW(DESKTOP, None, None, 0, GENERIC_ALL, None):
        raise ctypes.WinError(ctypes.get_last_error())
    info = StartupInfo()
    info.cb = ctypes.sizeof(info)
    info.desktop = DESKTOP
    info.flags = STARTF_USESTDHANDLES
    for name, stream in (("stdin", sys.stdin), ("stdout", sys.stdout), ("stderr", sys.stderr)):
        handle = msvcrt.get_osfhandle(stream.fileno())
        kernel32.SetHandleInformation(handle, 1, 1)
        setattr(info, name, handle)

    # Stopping this launcher closes the job, which closes the game too.
    job = kernel32.CreateJobObjectW(None, None)
    limits = JobLimits()
    limits.flags = JOB_KILL_ON_CLOSE
    kernel32.SetInformationJobObject(job, JOB_EXTENDED_LIMITS, ctypes.byref(limits), ctypes.sizeof(limits))

    process = ProcessInfo()
    command = ctypes.create_unicode_buffer(subprocess.list2cmdline(sys.argv[1:]))
    if not kernel32.CreateProcessW(None, command, None, None, True, CREATE_SUSPENDED, None, None,
                                   ctypes.byref(info), ctypes.byref(process)):
        raise ctypes.WinError(ctypes.get_last_error())
    kernel32.AssignProcessToJobObject(job, process.process)
    kernel32.ResumeThread(process.thread)
    kernel32.WaitForSingleObject(process.process, INFINITE)
    code = wintypes.DWORD()
    kernel32.GetExitCodeProcess(process.process, ctypes.byref(code))
    return code.value


sys.exit(main())
