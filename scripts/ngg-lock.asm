; NextGenGraphics decodes on its own NULLREF device, the game device is only touched by the main thread
; nasm -f bin -o ngg-lock.bin ngg-lock.asm, the result is the first ngg-lock edit in nfsmw_fixes.ps1
bits 32
org 0x1000CA00

%define IAT_GETMODULE  0x1011B11C
%define IAT_GETPROC    0x1011B120
%define IAT_SLEEP      0x1011B0D8
%define IAT_TEX2D      0x1011B768
%define IAT_TEXVOL     0x1011B764
%define GAME_D3D9      0x982BD8

; free space after the end of .data, zero at start
%define S       0x1011AF00
%define STATE   S+0x00          ; 0 idle, 1 create, 2 locked, 3 copied, 4 done, 5 direct load
%define SRC     S+0x04
%define DST     S+0x08
%define LEVELS  S+0x0C
%define WIDTH   S+0x10
%define HEIGHT  S+0x14
%define FORMAT  S+0x18
%define RESULT  S+0x1C
%define WDEV    S+0x20          ; -1 when the device could not be created
%define LOADEX  S+0x24
%define GDEV    S+0x28
%define LOADER  S+0x2C
%define RECTS   S+0x30          ; 16 x pitch, bits

%macro delta 0                  ; ebx = load address - preferred address
    call %%here
%%here:
    pop ebx
    sub ebx, %%here
%endmacro

; stdcall (device, path, out texture), called on the worker instead of D3DXCreateTextureFromFileA
load_2d:
    push ebp
    mov ebp, esp
    sub esp, 0x40
    push ebx
    push esi
    push edi
    delta
    mov eax, [ebp+8]
    mov [ebx+GDEV], eax
    cmp dword [ebx+WDEV], 0
    jne .ready
    call init
.ready:
    cmp dword [ebx+WDEV], -1
    je .direct
    lea eax, [ebp-4]
    mov dword [eax], 0
    push eax
    push 0
    push 0
    push 0
    push -1
    push -1
    push 2                      ; D3DPOOL_SYSTEMMEM
    push 0
    push 0
    push -1
    push -1
    push -1
    push dword [ebp+12]
    push dword [ebx+WDEV]
    call [ebx+LOADEX]
    test eax, eax
    js .exit
    mov esi, [ebp-4]
    mov ecx, [esi]
    push esi
    call [ecx+13*4]             ; GetLevelCount
    mov [ebx+LEVELS], eax
    cmp eax, 16
    ja .unsupported
    lea eax, [ebp-0x30]
    push eax
    push 0
    push esi
    mov ecx, [esi]
    call [ecx+17*4]             ; GetLevelDesc
    mov eax, [ebp-0x30]
    mov [ebx+FORMAT], eax
    cmp eax, 0xFFFF
    jbe .plain
    and eax, 0xFFFFFF
    cmp eax, 'DXT'
    jne .unsupported
.plain:
    mov eax, [ebp-0x30+0x18]
    mov [ebx+WIDTH], eax
    mov eax, [ebp-0x30+0x1C]
    mov [ebx+HEIGHT], eax
    mov eax, 1
    call post
    cmp dword [ebx+STATE], 2
    jne .finish
    xor edi, edi
.level:
    push 0x10                   ; D3DLOCK_READONLY
    push 0
    lea eax, [ebp-0x38]
    push eax
    push edi
    push dword [ebp-4]
    mov ecx, [ebp-4]
    mov ecx, [ecx]
    call [ecx+19*4]             ; LockRect
    test eax, eax
    js .next
    push edi
    mov ecx, edi
    mov edx, [ebx+HEIGHT]
    shr edx, cl
    jnz .tall
    inc edx
.tall:
    cmp dword [ebx+FORMAT], 0xFFFF
    jbe .rows
    add edx, 3
    shr edx, 2
.rows:
    mov esi, [ebp-0x34]
    mov eax, [ebx+RECTS+edi*8]
    mov edi, [ebx+RECTS+edi*8+4]
.row:
    push esi
    push edi
    mov ecx, [ebp-0x38]
    cmp ecx, eax
    jbe .copy
    mov ecx, eax
.copy:
    rep movsb
    pop edi
    pop esi
    add esi, [ebp-0x38]
    add edi, eax
    dec edx
    jnz .row
    pop edi
    push edi
    push dword [ebp-4]
    mov ecx, [ebp-4]
    mov ecx, [ecx]
    call [ecx+20*4]             ; UnlockRect
.next:
    inc edi
    cmp edi, [ebx+LEVELS]
    jb .level
    mov eax, 3
    call post
.finish:
    call release_src
    jmp .take
.unsupported:
    call release_src
.direct:
    mov eax, [ebx+IAT_TEX2D]
.load:
    mov [ebx+LOADER], eax
    mov eax, [ebp+12]
    mov [ebx+SRC], eax
    mov eax, 5
    call post
.take:
    mov eax, [ebx+DST]
    mov ecx, [ebp+16]
    mov [ecx], eax
    mov eax, [ebx+RESULT]
    mov dword [ebx+STATE], 0
.exit:
    pop edi
    pop esi
    pop ebx
    leave
    ret 12

; the same for D3DXCreateVolumeTextureFromFileA, these are few and small, so the main thread loads them
load_volume:
    push ebp
    mov ebp, esp
    sub esp, 0x40
    push ebx
    push esi
    push edi
    delta
    mov eax, [ebp+8]
    mov [ebx+GDEV], eax
    mov eax, [ebx+IAT_TEXVOL]
    jmp load_2d.load

release_src:
    mov eax, [ebp-4]
    mov ecx, [eax]
    push eax
    call [ecx+2*4]
    ret

; hands state eax to the main thread and waits until it changes
post:
    push esi
    mov esi, eax
    mov [ebx+STATE], eax
.wait:
    push 1
    call [ebx+IAT_SLEEP]
    cmp [ebx+STATE], esi
    je .wait
    pop esi
    ret

init:
    push ebp
    mov ebp, esp
    sub esp, 56
    push edi
    mov dword [ebx+WDEV], -1
    lea eax, [ebx+name_d3dx]
    push eax
    call [ebx+IAT_GETMODULE]
    test eax, eax
    jz .done
    lea ecx, [ebx+name_loadex]
    push ecx
    push eax
    call [ebx+IAT_GETPROC]
    test eax, eax
    jz .done
    mov [ebx+LOADEX], eax
    lea eax, [ebx+name_user32]
    push eax
    call [ebx+IAT_GETMODULE]
    test eax, eax
    jz .done
    lea ecx, [ebx+name_desktop]
    push ecx
    push eax
    call [ebx+IAT_GETPROC]
    test eax, eax
    jz .done
    call eax
    mov edx, eax
    lea edi, [ebp-56]
    mov ecx, 14
    xor eax, eax
    rep stosd
    mov dword [ebp-56], 64
    mov dword [ebp-52], 64
    mov dword [ebp-48], 22      ; D3DFMT_X8R8G8B8
    mov dword [ebp-44], 1
    mov dword [ebp-32], 1       ; D3DSWAPEFFECT_DISCARD
    mov [ebp-28], edx
    mov dword [ebp-24], 1       ; Windowed
    mov ecx, [GAME_D3D9]
    test ecx, ecx
    jz .system
    call create_device
    test eax, eax
    jnz .created
.system:                        ; dgVoodoo has no NULLREF device, the d3d9.dll of Windows does
    call system_d3d9
    test eax, eax
    jz .done
    mov ecx, eax
    call create_device
    test eax, eax
    jz .done
.created:
    mov [ebx+WDEV], eax
.done:
    pop edi
    leave
    ret

; ecx = IDirect3D9, uses the frame of init, returns the device or 0
create_device:
    push 0
    mov eax, esp
    push eax
    lea eax, [ebp-56]
    push eax
    push 0x46                   ; hardware vertex processing, multithreaded, keep the FPU mode
    push dword [ebp-28]
    push 4                      ; D3DDEVTYPE_NULLREF
    push 0
    push ecx
    mov ecx, [ecx]
    call [ecx+16*4]             ; CreateDevice
    pop ecx
    test eax, eax
    mov eax, ecx
    jns .exit
    xor eax, eax
.exit:
    ret

; returns IDirect3D9 or 0
system_d3d9:
    push ebp
    mov ebp, esp
    sub esp, 264
    push esi
    lea eax, [ebx+name_kernel32]
    push eax
    call [ebx+IAT_GETMODULE]
    test eax, eax
    jz .exit
    mov esi, eax
    lea ecx, [ebx+name_sysdir]
    push ecx
    push esi
    call [ebx+IAT_GETPROC]
    test eax, eax
    jz .exit
    push 240
    lea ecx, [ebp-264]
    push ecx
    call eax
    test eax, eax
    jz .exit
    cmp eax, 240
    jae .failed
    mov dword [ebp-264+eax], '\d3d'
    mov dword [ebp-260+eax], '9.dl'
    mov word [ebp-256+eax], 'l'
    lea ecx, [ebx+name_loadlib]
    push ecx
    push esi
    call [ebx+IAT_GETPROC]
    test eax, eax
    jz .exit
    lea ecx, [ebp-264]
    push ecx
    call eax
    test eax, eax
    jz .exit
    lea ecx, [ebx+name_create9]
    push ecx
    push eax
    call [ebx+IAT_GETPROC]
    test eax, eax
    jz .exit
    push 32                     ; D3D_SDK_VERSION
    call eax
    jmp .exit
.failed:
    xor eax, eax
.exit:
    pop esi
    leave
    ret

; entered from 0x100706E0, which the main thread runs every frame
frame:
    pushad
    delta
    mov eax, [ebx+STATE]
    cmp eax, 1
    je .create
    cmp eax, 3
    je .unlock
    cmp eax, 5
    je .direct
.back:
    popad
    push ebp
    mov ebp, esp
    and esp, 0xFFFFFFF0
    jmp 0x100706E6
.create:
    mov dword [ebx+DST], 0
    lea eax, [ebx+DST]
    push 0
    push eax
    push 1                      ; D3DPOOL_MANAGED
    push dword [ebx+FORMAT]
    push 0
    push dword [ebx+LEVELS]
    push dword [ebx+HEIGHT]
    push dword [ebx+WIDTH]
    mov ecx, [ebx+GDEV]
    push ecx
    mov ecx, [ecx]
    call [ecx+23*4]             ; CreateTexture
    mov [ebx+RESULT], eax
    test eax, eax
    js .done
    xor edi, edi
.lock:
    push 0
    push 0
    lea eax, [ebx+RECTS+edi*8]
    push eax
    push edi
    mov ecx, [ebx+DST]
    push ecx
    mov ecx, [ecx]
    call [ecx+19*4]             ; LockRect
    test eax, eax
    js .failed
    inc edi
    cmp edi, [ebx+LEVELS]
    jb .lock
    mov dword [ebx+STATE], 2
    jmp .back
.failed:
    mov [ebx+RESULT], eax
    mov ecx, [ebx+DST]
    push ecx
    mov ecx, [ecx]
    call [ecx+2*4]
    mov dword [ebx+DST], 0
    jmp .done
.unlock:
    xor edi, edi
.unlock_next:
    push edi
    mov ecx, [ebx+DST]
    push ecx
    mov ecx, [ecx]
    call [ecx+20*4]             ; UnlockRect
    inc edi
    cmp edi, [ebx+LEVELS]
    jb .unlock_next
    jmp .done
.direct:
    mov dword [ebx+DST], 0
    lea eax, [ebx+DST]
    push eax
    push dword [ebx+SRC]
    push dword [ebx+GDEV]
    call [ebx+LOADER]
    mov [ebx+RESULT], eax
.done:
    mov dword [ebx+STATE], 4
    jmp .back

name_loadex  db 'D3DXCreateTextureFromFileExA', 0
name_desktop db 'GetDesktopWindow', 0
name_sysdir  db 'GetSystemDirectoryA', 0
name_loadlib db 'LoadLibraryA', 0
name_create9 db 'Direct3DCreate9', 0
align 2, db 0
name_d3dx    dw __utf16__('d3dx9_43.dll'), 0
name_user32  dw __utf16__('user32.dll'), 0
name_kernel32 dw __utf16__('kernel32.dll'), 0
