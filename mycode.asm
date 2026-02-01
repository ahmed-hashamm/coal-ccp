.model small
.stack 100h

.data
; --- MENU AND MESSAGES ---
menu db 13,10,"1.Add  2.View  3.Delete  4.Sort  5.Total  6.Save File  7.Exit",13,10,"Choice: $"

msgSr      db 13,10,"Enter Sr#: $"
msgName    db 13,10,"Enter Name (Initial): $"
msgWater   db 13,10,"Water (L): $"
msgFlour   db 13,10,"Flour (kg): $"
msgPulses  db 13,10,"Pulses (kg): $"
msgSaved   db 13,10,"Record Saved!$"
msgDel     db 13,10,"Enter Sr# to delete: $"
msgTotal   db 13,10,"Total Records: $"
msgHeader  db 13,10,13,10,"Sr  Nm  Wat  Flo  Pul",13,10,"-----------------------$"
newline    db 13,10,"$"

; --- FILE SYSTEM DATA ---
msgFileOk db 13,10,"Data saved to data.txt$"
msgFileEr db 13,10,"Error opening file!$"
msgLoadOk db 13,10,"Existing data loaded from file.$"
filename  db "data.txt", 0
handle    dw ?

; --- DATA STORAGE (Parallel Arrays) ---
sr      db 10 dup(0)
names   db 10 dup(0)
water   db 10 dup(0)
flour   db 10 dup(0)
pulses  db 10 dup(0)
count   db 0
temp    db ?
rowBuf  db "0 N 0 0 0", 13, 10 ; 11 bytes total

.code
main proc
    mov ax, @data
    mov ds, ax

    ; ================= LOAD FILE ON STARTUP =================
    mov ah, 3Dh         ; Open existing file
    mov al, 0           ; Read-only mode
    lea dx, filename
    int 21h
    jc menu_loop        ; If file doesn't exist, just go to menu
    mov handle, ax

load_loop:
    mov ah, 3Fh         ; Read from file
    mov bx, handle
    mov cx, 11          ; Read one row (11 bytes)
    lea dx, rowBuf
    int 21h
    
    cmp ax, 0           ; End of file?
    je finish_load

    ; Transfer rowBuf back to arrays
    mov bl, count
    xor bh, bh
    
    mov al, rowBuf[0]
    sub al, '0'
    mov sr[bx], al
    
    mov al, rowBuf[2]
    mov names[bx], al
    
    mov al, rowBuf[4]
    sub al, '0'
    mov water[bx], al
    
    mov al, rowBuf[6]
    sub al, '0'
    mov flour[bx], al
    
    mov al, rowBuf[8]
    sub al, '0'
    mov pulses[bx], al
    
    inc count
    jmp load_loop

finish_load:
    mov ah, 3Eh         ; Close file
    mov bx, handle
    int 21h
    lea dx, msgLoadOk
    mov ah, 09h
    int 21h

    ; ================= MAIN MENU =================
menu_loop:
    lea dx, menu
    mov ah, 09h
    int 21h

    mov ah, 01h
    int 21h
    sub al, '0'
    
    cmp al, 1
    je add_rec
    cmp al, 2
    je view_rec
    cmp al, 3
    je del_rec
    cmp al, 4
    je sort_rec
    cmp al, 5
    je total_rec
    cmp al, 6
    je save_to_file
    cmp al, 7
    je exit_prog
    jmp menu_loop

; ================= ADD =================
add_rec:
    mov bl, count
    xor bh, bh

    lea dx, msgSr
    mov ah, 09h
    int 21h
    mov ah, 01h
    int 21h
    sub al, '0'
    mov sr[bx], al

    lea dx, msgName
    mov ah, 09h
    int 21h
    mov ah, 01h
    int 21h
    mov names[bx], al

    lea dx, msgWater
    mov ah, 09h
    int 21h
    mov ah, 01h
    int 21h
    sub al, '0'
    mov water[bx], al

    lea dx, msgFlour
    mov ah, 09h
    int 21h
    mov ah, 01h
    int 21h
    sub al, '0'
    mov flour[bx], al

    lea dx, msgPulses
    mov ah, 09h
    int 21h
    mov ah, 01h
    int 21h
    sub al, '0'
    mov pulses[bx], al

    inc count
    lea dx, msgSaved
    mov ah, 09h
    int 21h
    jmp menu_loop

; ================= VIEW =================
view_rec:
    lea dx, msgHeader
    mov ah, 09h
    int 21h
    
    mov cl, count
    xor ch, ch
    jcxz menu_loop
    mov si, 0
v_loop:
    lea dx, newline
    mov ah, 09h
    int 21h

    mov ah, 02h
    mov dl, sr[si]
    add dl, '0'
    int 21h
    mov dl, ' '
    int 21h
    int 21h

    mov dl, names[si]
    int 21h
    mov dl, ' '
    int 21h
    int 21h

    mov dl, water[si]
    add dl, '0'
    int 21h
    mov dl, ' '
    int 21h
    int 21h

    mov dl, flour[si]
    add dl, '0'
    int 21h
    mov dl, ' '
    int 21h
    int 21h

    mov dl, pulses[si]
    add dl, '0'
    int 21h

    inc si
    loop v_loop
    jmp menu_loop

; ================= DELETE =================
del_rec:
    lea dx, msgDel
    mov ah, 09h
    int 21h
    mov ah, 01h
    int 21h
    sub al, '0'

    mov cl, count
    xor ch, ch
    mov si, 0
find_del:
    jcxz menu_loop
    cmp sr[si], al
    je shift_left
    inc si
    loop find_del
    jmp menu_loop

shift_left:
    mov di, si
    inc di
shift_loop:
    mov bl, count
    xor bh, bh
    cmp di, bx          
    jae done_del

    mov al, sr[di]
    mov sr[si], al
    mov al, names[di]
    mov names[si], al
    mov al, water[di]
    mov water[si], al
    mov al, flour[di]
    mov flour[si], al
    mov al, pulses[di]
    mov pulses[si], al

    inc si
    inc di
    jmp shift_loop

done_del:
    dec count
    jmp menu_loop

; ================= SORT =================
sort_rec:
    mov cl, count
    xor ch, ch
    jcxz menu_loop
    dec cx
outer:
    push cx
    mov si, 0
inner:
    mov al, water[si]
    mov bl, water[si+1]
    cmp al, bl
    jbe no_swap

    xchg al, water[si+1]
    mov water[si], al

    mov al, sr[si]
    xchg al, sr[si+1]
    mov sr[si], al

    mov al, names[si]
    xchg al, names[si+1]
    mov names[si], al

    mov al, flour[si]
    xchg al, flour[si+1]
    mov flour[si], al

    mov al, pulses[si]
    xchg al, pulses[si+1]
    mov pulses[si], al

no_swap:
    inc si
    loop inner
    pop cx
    loop outer
    jmp menu_loop

; ================= TOTAL =================
total_rec:
    lea dx, msgTotal
    mov ah, 09h
    int 21h
    mov dl, count
    add dl, '0'
    mov ah, 02h
    int 21h
    jmp menu_loop

; ================= SAVE TO FILE =================
save_to_file:
    mov ah, 3Ch         ; Create file
    mov cx, 0           
    lea dx, filename
    int 21h
    jc file_error
    mov handle, ax      

    mov cl, count
    xor ch, ch
    jcxz close_file
    mov si, 0
write_loop:
    push cx
    mov al, sr[si]
    add al, '0'
    mov rowBuf[0], al
    mov al, names[si]
    mov rowBuf[2], al
    mov al, water[si]
    add al, '0'
    mov rowBuf[4], al
    mov al, flour[si]
    add al, '0'
    mov rowBuf[6], al
    mov al, pulses[si]
    add al, '0'
    mov rowBuf[8], al

    mov ah, 40h         ; Write
    mov bx, handle
    mov cx, 11          
    lea dx, rowBuf
    int 21h
    inc si
    pop cx
    loop write_loop

close_file:
    mov ah, 3Eh         ; Close
    mov bx, handle
    int 21h
    lea dx, msgFileOk
    mov ah, 09h
    int 21h
    jmp menu_loop

file_error:
    lea dx, msgFileEr
    mov ah, 09h
    int 21h
    jmp menu_loop

exit_prog:
    mov ah, 4Ch
    int 21h
main endp
end main