	.section	__TEXT,__text,regular,pure_instructions
	.build_version ios, 15, 0	sdk_version 26, 2
	.ptrauth_abi_version 0
	.ptrauth_abi_version 0
	.p2align	2                               ; -- Begin function vkesp_ctor
_vkesp_ctor:                            ; @vkesp_ctor
	.cfi_startproc
; %bb.0:
	pacibsp
	stp	x22, x21, [sp, #-48]!           ; 16-byte Folded Spill
	stp	x20, x19, [sp, #16]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #32]             ; 16-byte Folded Spill
	add	x29, sp, #32
	.cfi_def_cfa w29, 16
	.cfi_offset w30, -8
	.cfi_offset w29, -16
	.cfi_offset w19, -24
	.cfi_offset w20, -32
	.cfi_offset w21, -40
	.cfi_offset w22, -48
	mov	x0, #0                          ; =0x0
	mov	w1, #12032                      ; =0x2f00
	movk	w1, #22888, lsl #16
	bl	_dispatch_time
	mov	x19, x0
	bl	_rl_tweak_queue
	mov	x29, x29
	bl	_objc_retainAutoreleasedReturnValue
	mov	x20, x0
Lloh0:
	adrp	x0, ___block_literal_global@PAGE
Lloh1:
	add	x0, x0, ___block_literal_global@PAGEOFF
	bl	_rl_guard
	mov	x29, x29
	bl	_objc_retainAutoreleasedReturnValue
	mov	x21, x0
	mov	x0, x19
	mov	x1, x20
	mov	x2, x21
	bl	_dispatch_after
	mov	x0, x21
	bl	_objc_release
	mov	x0, x20
	ldp	x29, x30, [sp, #32]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #16]             ; 16-byte Folded Reload
	ldp	x22, x21, [sp], #48             ; 16-byte Folded Reload
	autibsp
	eor	x16, x30, x30, lsl #1
	tbz	x16, #62, Ltmp136
	brk	#0xc471
Ltmp136:
	b	_objc_release
	.loh AdrpAdd	Lloh0, Lloh1
	.cfi_endproc
                                        ; -- End function
	.p2align	2                               ; -- Begin function __vkesp_ctor_block_invoke
___vkesp_ctor_block_invoke:             ; @__vkesp_ctor_block_invoke
	.cfi_startproc
; %bb.0:
	pacibsp
	stp	x29, x30, [sp, #-16]!           ; 16-byte Folded Spill
	mov	x29, sp
	.cfi_def_cfa w29, 16
	.cfi_offset w30, -8
	.cfi_offset w29, -16
Lloh2:
	adrp	x0, l__unnamed_cfstring_@PAGE
Lloh3:
	add	x0, x0, l__unnamed_cfstring_@PAGEOFF
	bl	_rl_log
	ldp	x29, x30, [sp], #16             ; 16-byte Folded Reload
	autibsp
	eor	x16, x30, x30, lsl #1
	tbz	x16, #62, Ltmp137
	brk	#0xc471
Ltmp137:
	b	_vkesp_retry
	.loh AdrpAdd	Lloh2, Lloh3
	.cfi_endproc
                                        ; -- End function
	.p2align	2                               ; -- Begin function vkesp_retry
_vkesp_retry:                           ; @vkesp_retry
	.cfi_startproc
; %bb.0:
	pacibsp
	stp	x22, x21, [sp, #-48]!           ; 16-byte Folded Spill
	stp	x20, x19, [sp, #16]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #32]             ; 16-byte Folded Spill
	add	x29, sp, #32
	.cfi_def_cfa w29, 16
	.cfi_offset w30, -8
	.cfi_offset w29, -16
	.cfi_offset w19, -24
	.cfi_offset w20, -32
	.cfi_offset w21, -40
	.cfi_offset w22, -48
	adrp	x19, _gStarted@PAGE
	ldrb	w8, [x19, _gStarted@PAGEOFF]
	tbnz	w8, #0, LBB2_3
; %bb.1:
	mov	w8, #1                          ; =0x1
	strb	w8, [x19, _gStarted@PAGEOFF]
	adrp	x9, _gRun@PAGE
	str	w8, [x9, _gRun@PAGEOFF]
Lloh4:
	adrp	x0, _gThread@PAGE
Lloh5:
	add	x0, x0, _gThread@PAGEOFF
	adrp	x16, _vkesp_thread@PAGE
	add	x16, x16, _vkesp_thread@PAGEOFF
	paciza	x16
	mov	x2, x16
	mov	x1, #0                          ; =0x0
	mov	x3, #0                          ; =0x0
	bl	_pthread_create
	cbz	w0, LBB2_3
; %bb.2:
	strb	wzr, [x19, _gStarted@PAGEOFF]
Lloh6:
	adrp	x0, l__unnamed_cfstring_.6@PAGE
Lloh7:
	add	x0, x0, l__unnamed_cfstring_.6@PAGEOFF
	bl	_rl_log
LBB2_3:
	mov	x1, #61952                      ; =0xf200
	movk	x1, #10757, lsl #16
	movk	x1, #1, lsl #32
	mov	x0, #0                          ; =0x0
	bl	_dispatch_time
	mov	x19, x0
	bl	_rl_tweak_queue
	mov	x29, x29
	bl	_objc_retainAutoreleasedReturnValue
	mov	x20, x0
Lloh8:
	adrp	x0, ___block_literal_global.3@PAGE
Lloh9:
	add	x0, x0, ___block_literal_global.3@PAGEOFF
	bl	_rl_guard
	mov	x29, x29
	bl	_objc_retainAutoreleasedReturnValue
	mov	x21, x0
	mov	x0, x19
	mov	x1, x20
	mov	x2, x21
	bl	_dispatch_after
	mov	x0, x21
	bl	_objc_release
	mov	x0, x20
	ldp	x29, x30, [sp, #32]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #16]             ; 16-byte Folded Reload
	ldp	x22, x21, [sp], #48             ; 16-byte Folded Reload
	autibsp
	eor	x16, x30, x30, lsl #1
	tbz	x16, #62, Ltmp138
	brk	#0xc471
Ltmp138:
	b	_objc_release
	.loh AdrpAdd	Lloh4, Lloh5
	.loh AdrpAdd	Lloh6, Lloh7
	.loh AdrpAdd	Lloh8, Lloh9
	.cfi_endproc
                                        ; -- End function
	.p2align	2                               ; -- Begin function __vkesp_retry_block_invoke
___vkesp_retry_block_invoke:            ; @__vkesp_retry_block_invoke
	.cfi_startproc
; %bb.0:
	b	_vkesp_retry
	.cfi_endproc
                                        ; -- End function
	.p2align	2                               ; -- Begin function vkesp_thread
_vkesp_thread:                          ; @vkesp_thread
	.cfi_startproc
; %bb.0:
	pacibsp
	sub	sp, sp, #48
	stp	x20, x19, [sp, #16]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #32]             ; 16-byte Folded Spill
	add	x29, sp, #32
	.cfi_def_cfa w29, 16
	.cfi_offset w30, -8
	.cfi_offset w29, -16
	.cfi_offset w19, -24
	.cfi_offset w20, -32
	bl	_objc_autoreleasePoolPush
	mov	x19, x0
	adrp	x16, _vkesp_session@PAGE
	add	x16, x16, _vkesp_session@PAGEOFF
	paciza	x16
	mov	x0, x16
	bl	_kernel_run
                                        ; kill: def $w0 killed $w0 def $x0
	str	x0, [sp]
Lloh10:
	adrp	x0, l__unnamed_cfstring_.9@PAGE
Lloh11:
	add	x0, x0, l__unnamed_cfstring_.9@PAGEOFF
	bl	_rl_log
	mov	x0, x19
	bl	_objc_autoreleasePoolPop
	adrp	x8, _gStarted@PAGE
	strb	wzr, [x8, _gStarted@PAGEOFF]
	mov	x0, #0                          ; =0x0
	ldp	x29, x30, [sp, #32]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #16]             ; 16-byte Folded Reload
	add	sp, sp, #48
	retab
	.loh AdrpAdd	Lloh10, Lloh11
	.cfi_endproc
                                        ; -- End function
	.section	__TEXT,__literal8,8byte_literals
	.p2align	3, 0x0                          ; -- Begin function vkesp_session
lCPI5_0:
	.quad	0x3f91df46a2529d39              ; double 0.017453292519943295
lCPI5_1:
	.quad	0x3ff6666666666666              ; double 1.3999999999999999
lCPI5_2:
	.quad	0x3fdccccccccccccd              ; double 0.45000000000000001
	.section	__TEXT,__text,regular,pure_instructions
	.p2align	2
_vkesp_session:                         ; @vkesp_session
	.cfi_startproc
; %bb.0:
	pacibsp
	sub	sp, sp, #352
	stp	d15, d14, [sp, #192]            ; 16-byte Folded Spill
	stp	d13, d12, [sp, #208]            ; 16-byte Folded Spill
	stp	d11, d10, [sp, #224]            ; 16-byte Folded Spill
	stp	d9, d8, [sp, #240]              ; 16-byte Folded Spill
	stp	x28, x27, [sp, #256]            ; 16-byte Folded Spill
	stp	x26, x25, [sp, #272]            ; 16-byte Folded Spill
	stp	x24, x23, [sp, #288]            ; 16-byte Folded Spill
	stp	x22, x21, [sp, #304]            ; 16-byte Folded Spill
	stp	x20, x19, [sp, #320]            ; 16-byte Folded Spill
	stp	x29, x30, [sp, #336]            ; 16-byte Folded Spill
	add	x29, sp, #336
	.cfi_def_cfa w29, 16
	.cfi_offset w30, -8
	.cfi_offset w29, -16
	.cfi_offset w19, -24
	.cfi_offset w20, -32
	.cfi_offset w21, -40
	.cfi_offset w22, -48
	.cfi_offset w23, -56
	.cfi_offset w24, -64
	.cfi_offset w25, -72
	.cfi_offset w26, -80
	.cfi_offset w27, -88
	.cfi_offset w28, -96
	.cfi_offset b8, -104
	.cfi_offset b9, -112
	.cfi_offset b10, -120
	.cfi_offset b11, -128
	.cfi_offset b12, -136
	.cfi_offset b13, -144
	.cfi_offset b14, -152
	.cfi_offset b15, -160
	adrp	x21, _gRun@PAGE
	ldr	w8, [x21, _gRun@PAGEOFF]
	cbz	w8, LBB5_69
; %bb.1:
	adrp	x23, _gBase@PAGE
	mov	w26, #16777214                  ; =0xfffffe
	adrp	x24, _gBoxCount@PAGE
	adrp	x25, _gGnames@PAGE
	adrp	x27, _gTick@PAGE
	fmov	s8, #20.00000000
Lloh12:
	adrp	x8, lCPI5_0@PAGE
Lloh13:
	ldr	d0, [x8, lCPI5_0@PAGEOFF]
	str	d0, [sp, #56]                   ; 8-byte Folded Spill
Lloh14:
	adrp	x8, lCPI5_1@PAGE
Lloh15:
	ldr	d0, [x8, lCPI5_1@PAGEOFF]
	str	d0, [sp, #48]                   ; 8-byte Folded Spill
Lloh16:
	adrp	x8, lCPI5_2@PAGE
Lloh17:
	ldr	d0, [x8, lCPI5_2@PAGEOFF]
	str	d0, [sp, #80]                   ; 8-byte Folded Spill
LBB5_2:                                 ; =>This Loop Header: Depth=1
                                        ;     Child Loop BB5_9 Depth 2
                                        ;     Child Loop BB5_32 Depth 2
                                        ;     Child Loop BB5_46 Depth 2
	ldr	x8, [x23, _gBase@PAGEOFF]
	cbnz	x8, LBB5_20
; %bb.3:                                ;   in Loop: Header=BB5_2 Depth=1
	bl	_fc_proc
	mov	x20, x0
	cbz	x0, LBB5_18
; %bb.4:                                ;   in Loop: Header=BB5_2 Depth=1
	stur	xzr, [x29, #-160]
	add	x0, x20, #24
	sub	x1, x29, #160
	mov	w2, #8                          ; =0x8
	bl	_fc_kread
	ldur	x8, [x29, #-160]
	cbz	x8, LBB5_18
; %bb.5:                                ;   in Loop: Header=BB5_2 Depth=1
	stur	xzr, [x29, #-160]
	add	x0, x8, #8
	sub	x1, x29, #160
	mov	w2, #8                          ; =0x8
	bl	_fc_kread
	ldur	x8, [x29, #-160]
	cbz	x8, LBB5_18
; %bb.6:                                ;   in Loop: Header=BB5_2 Depth=1
	stur	xzr, [x29, #-160]
	add	x0, x8, #40
	sub	x1, x29, #160
	mov	w2, #8                          ; =0x8
	bl	_fc_kread
	ldur	x22, [x29, #-160]
	cbz	x22, LBB5_19
; %bb.7:                                ;   in Loop: Header=BB5_2 Depth=1
	stur	xzr, [x29, #-160]
	sub	x1, x29, #160
	mov	x0, x22
	mov	w2, #8                          ; =0x8
	bl	_fc_kread
	ldur	x23, [x29, #-160]
	cmp	x26, x23, lsr #40
	b.ne	LBB5_17
; %bb.8:                                ;   in Loop: Header=BB5_2 Depth=1
	mov	x19, x21
	mov	w21, #0                         ; =0x0
LBB5_9:                                 ;   Parent Loop BB5_2 Depth=1
                                        ; =>  This Inner Loop Header: Depth=2
	stur	xzr, [x29, #-160]
	add	x0, x23, #16
	sub	x1, x29, #160
	mov	w2, #8                          ; =0x8
	bl	_fc_kread
	ldur	x25, [x29, #-160]
	stur	xzr, [x29, #-160]
	add	x0, x23, #24
	sub	x1, x29, #160
	mov	w2, #8                          ; =0x8
	bl	_fc_kread
	ldur	x8, [x29, #-160]
	subs	x8, x8, x25
	b.ls	LBB5_12
; %bb.10:                               ;   in Loop: Header=BB5_9 Depth=2
	sub	x8, x8, #8, lsl #12             ; =32768
	mov	w9, #536838144                  ; =0x1fff8000
	cmp	x8, x9
	b.hi	LBB5_12
; %bb.11:                               ;   in Loop: Header=BB5_9 Depth=2
	stur	wzr, [x29, #-160]
	sub	x1, x29, #160
	mov	x0, x25
	mov	w2, #4                          ; =0x4
	bl	_fc_kread
	ldur	w8, [x29, #-160]
	mov	w9, #64207                      ; =0xfacf
	movk	w9, #65261, lsl #16
	cmp	w8, w9
	b.eq	LBB5_67
LBB5_12:                                ;   in Loop: Header=BB5_9 Depth=2
	stur	xzr, [x29, #-160]
	add	x0, x23, #8
	sub	x1, x29, #160
	mov	w2, #8                          ; =0x8
	bl	_fc_kread
	ldur	x8, [x29, #-160]
	cbz	x8, LBB5_66
; %bb.13:                               ;   in Loop: Header=BB5_9 Depth=2
	cmp	x8, x23
	adrp	x25, _gGnames@PAGE
	b.eq	LBB5_16
; %bb.14:                               ;   in Loop: Header=BB5_9 Depth=2
	cmp	w21, #4094
	b.hi	LBB5_16
; %bb.15:                               ;   in Loop: Header=BB5_9 Depth=2
	add	w21, w21, #1
	and	x9, x8, #0xffffff0000000000
	mov	x23, x8
	mov	x8, #-2199023255552             ; =0xfffffe0000000000
	cmp	x9, x8
	b.eq	LBB5_9
LBB5_16:                                ;   in Loop: Header=BB5_2 Depth=1
	mov	x21, x19
LBB5_17:                                ;   in Loop: Header=BB5_2 Depth=1
	adrp	x23, _gBase@PAGE
	b	LBB5_19
LBB5_18:                                ;   in Loop: Header=BB5_2 Depth=1
	mov	x22, #0                         ; =0x0
LBB5_19:                                ;   in Loop: Header=BB5_2 Depth=1
	ldr	x8, [x23, _gBase@PAGEOFF]
	stp	x20, x22, [sp, #8]
	str	x8, [sp]
Lloh18:
	adrp	x0, l__unnamed_cfstring_.14@PAGE
Lloh19:
	add	x0, x0, l__unnamed_cfstring_.14@PAGEOFF
	bl	_rl_log
	ldr	x8, [x23, _gBase@PAGEOFF]
LBB5_20:                                ;   in Loop: Header=BB5_2 Depth=1
	str	wzr, [x24, _gBoxCount@PAGEOFF]
	adrp	x9, _gCharN@PAGE
	str	wzr, [x9, _gCharN@PAGEOFF]
	ldr	x9, [x25, _gGnames@PAGEOFF]
	cmp	x9, #0
	ccmp	x8, #0, #4, eq
	b.eq	LBB5_22
; %bb.21:                               ;   in Loop: Header=BB5_2 Depth=1
	stur	xzr, [x29, #-160]
	mov	w9, #27944                      ; =0x6d28
	movk	w9, #4744, lsl #16
	add	x0, x8, x9
	sub	x1, x29, #160
	mov	w2, #8                          ; =0x8
	bl	_fc_kread
	ldur	x8, [x29, #-160]
	str	x8, [x25, _gGnames@PAGEOFF]
	ldr	x8, [x23, _gBase@PAGEOFF]
LBB5_22:                                ;   in Loop: Header=BB5_2 Depth=1
	cbz	x8, LBB5_37
; %bb.23:                               ;   in Loop: Header=BB5_2 Depth=1
	stur	xzr, [x29, #-160]
	mov	w9, #41800                      ; =0xa348
	movk	w9, #4558, lsl #16
	add	x0, x8, x9
	sub	x1, x29, #160
	mov	w2, #8                          ; =0x8
	bl	_fc_kread
	ldur	x20, [x29, #-160]
	cbz	x20, LBB5_37
; %bb.24:                               ;   in Loop: Header=BB5_2 Depth=1
	stur	xzr, [x29, #-160]
	add	x0, x20, #48
	sub	x1, x29, #160
	mov	w2, #8                          ; =0x8
	bl	_fc_kread
	ldur	x19, [x29, #-160]
	cmp	x26, x19, lsr #40
	b.eq	LBB5_29
; %bb.25:                               ;   in Loop: Header=BB5_2 Depth=1
	stur	xzr, [x29, #-160]
	add	x0, x20, #184
	sub	x1, x29, #160
	mov	w2, #8                          ; =0x8
	bl	_fc_kread
	ldur	x19, [x29, #-160]
	cmp	x26, x19, lsr #40
	b.eq	LBB5_29
; %bb.26:                               ;   in Loop: Header=BB5_2 Depth=1
	stur	xzr, [x29, #-160]
	add	x0, x20, #168
	sub	x1, x29, #160
	mov	w2, #8                          ; =0x8
	bl	_fc_kread
	ldur	x0, [x29, #-160]
	cbz	x0, LBB5_28
; %bb.27:                               ;   in Loop: Header=BB5_2 Depth=1
	stur	xzr, [x29, #-160]
	sub	x1, x29, #160
	mov	w2, #8                          ; =0x8
	bl	_fc_kread
	ldur	x19, [x29, #-160]
LBB5_28:                                ;   in Loop: Header=BB5_2 Depth=1
	cbz	x19, LBB5_64
LBB5_29:                                ;   in Loop: Header=BB5_2 Depth=1
	stur	xzr, [x29, #-160]
	add	x0, x19, #160
	sub	x1, x29, #160
	mov	w2, #8                          ; =0x8
	bl	_fc_kread
	ldur	x28, [x29, #-160]
	stur	wzr, [x29, #-160]
	add	x0, x19, #168
	sub	x1, x29, #160
	mov	w2, #4                          ; =0x4
	bl	_fc_kread
	ldur	w8, [x29, #-160]
	cbz	x28, LBB5_39
; %bb.30:                               ;   in Loop: Header=BB5_2 Depth=1
	mov	w9, #-4097                      ; =0xffffefff
	add	w9, w8, w9
	cmn	w9, #1, lsl #12                 ; =4096
	b.lo	LBB5_39
; %bb.31:                               ;   in Loop: Header=BB5_2 Depth=1
	cmp	w8, #256
	mov	w9, #256                        ; =0x100
	csel	w19, w8, w9, lo
Lloh20:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_@PAGE
Lloh21:
	ldr	x20, [x8, _OBJC_SELECTOR_REFERENCES_@PAGEOFF]
Lloh22:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.28@PAGE
Lloh23:
	ldr	x22, [x8, _OBJC_SELECTOR_REFERENCES_.28@PAGEOFF]
	mov	x21, x19
	mov	x25, x28
LBB5_32:                                ;   Parent Loop BB5_2 Depth=1
                                        ; =>  This Inner Loop Header: Depth=2
	stur	xzr, [x29, #-160]
	sub	x1, x29, #160
	mov	x0, x25
	mov	w2, #8                          ; =0x8
	bl	_fc_kread
	ldur	x23, [x29, #-160]
	cmp	x26, x23, lsr #40
	b.ne	LBB5_34
; %bb.33:                               ;   in Loop: Header=BB5_32 Depth=2
	stur	wzr, [x29, #-160]
	add	x0, x23, #24
	sub	x1, x29, #160
	mov	w2, #4                          ; =0x4
	bl	_fc_kread
	ldur	w0, [x29, #-160]
	bl	_fname
	mov	x29, x29
	bl	_objc_retainAutoreleasedReturnValue
	mov	x26, x0
	mov	x1, x20
	bl	_objc_msgSend
	mov	x29, x29
	bl	_objc_retainAutoreleasedReturnValue
	mov	x27, x0
	mov	x1, x22
Lloh24:
	adrp	x2, l__unnamed_cfstring_.26@PAGE
Lloh25:
	add	x2, x2, l__unnamed_cfstring_.26@PAGEOFF
	bl	_objc_msgSend
	mov	x24, x0
	mov	x0, x27
	bl	_objc_release
	mov	x0, x26
	mov	w26, #16777214                  ; =0xfffffe
	bl	_objc_release
	tbnz	w24, #0, LBB5_43
LBB5_34:                                ;   in Loop: Header=BB5_32 Depth=2
	add	x25, x25, #8
	subs	x21, x21, #1
	b.ne	LBB5_32
; %bb.35:                               ;   in Loop: Header=BB5_2 Depth=1
	adrp	x27, _gTick@PAGE
	ldr	w8, [x27, _gTick@PAGEOFF]
	mov	w9, #52429                      ; =0xcccd
	movk	w9, #52428, lsl #16
	mov	w10, #39320                     ; =0x9998
	movk	w10, #6553, lsl #16
	madd	w8, w8, w9, w10
	ror	w8, w8, #2
	mov	w9, #52428                      ; =0xcccc
	movk	w9, #3276, lsl #16
	cmp	w8, w9
	adrp	x21, _gRun@PAGE
	adrp	x23, _gBase@PAGE
	adrp	x24, _gBoxCount@PAGE
	adrp	x25, _gGnames@PAGE
	b.hi	LBB5_42
; %bb.36:                               ;   in Loop: Header=BB5_2 Depth=1
Lloh26:
	adrp	x0, l__unnamed_cfstring_.31@PAGE
Lloh27:
	add	x0, x0, l__unnamed_cfstring_.31@PAGEOFF
	b	LBB5_41
LBB5_37:                                ;   in Loop: Header=BB5_2 Depth=1
	ldr	w8, [x27, _gTick@PAGEOFF]
	mov	w9, #52429                      ; =0xcccd
	movk	w9, #52428, lsl #16
	mov	w10, #39320                     ; =0x9998
	movk	w10, #6553, lsl #16
	madd	w8, w8, w9, w10
	ror	w8, w8, #2
	mov	w9, #52428                      ; =0xcccc
	movk	w9, #3276, lsl #16
	cmp	w8, w9
	b.hi	LBB5_42
; %bb.38:                               ;   in Loop: Header=BB5_2 Depth=1
	ldr	x8, [x23, _gBase@PAGEOFF]
	str	x8, [sp]
Lloh28:
	adrp	x0, l__unnamed_cfstring_.17@PAGE
Lloh29:
	add	x0, x0, l__unnamed_cfstring_.17@PAGEOFF
	b	LBB5_41
LBB5_39:                                ;   in Loop: Header=BB5_2 Depth=1
	adrp	x27, _gTick@PAGE
	ldr	w9, [x27, _gTick@PAGEOFF]
	mov	w10, #52429                     ; =0xcccd
	movk	w10, #52428, lsl #16
	mov	w11, #39320                     ; =0x9998
	movk	w11, #6553, lsl #16
	madd	w9, w9, w10, w11
	ror	w9, w9, #2
	mov	w10, #52428                     ; =0xcccc
	movk	w10, #3276, lsl #16
	cmp	w9, w10
	b.hi	LBB5_42
; %bb.40:                               ;   in Loop: Header=BB5_2 Depth=1
	str	x8, [sp]
Lloh30:
	adrp	x0, l__unnamed_cfstring_.23@PAGE
Lloh31:
	add	x0, x0, l__unnamed_cfstring_.23@PAGEOFF
LBB5_41:                                ;   in Loop: Header=BB5_2 Depth=1
	bl	_rl_log
LBB5_42:                                ;   in Loop: Header=BB5_2 Depth=1
	ldr	w8, [x27, _gTick@PAGEOFF]
	add	w8, w8, #1
	str	w8, [x27, _gTick@PAGEOFF]
	bl	_rl_tweak_queue
	mov	x29, x29
	bl	_objc_retainAutoreleasedReturnValue
	mov	x20, x0
Lloh32:
	adrp	x0, ___block_literal_global.11@PAGE
Lloh33:
	add	x0, x0, ___block_literal_global.11@PAGEOFF
	bl	_rl_guard
	mov	x29, x29
	bl	_objc_retainAutoreleasedReturnValue
	mov	x22, x0
	mov	x0, x20
	mov	x1, x22
	bl	_dispatch_async
	mov	x0, x22
	bl	_objc_release
	mov	x0, x20
	bl	_objc_release
	mov	w0, #50000                      ; =0xc350
	bl	_usleep
	ldr	w8, [x21, _gRun@PAGEOFF]
	cbnz	w8, LBB5_2
	b	LBB5_69
LBB5_43:                                ;   in Loop: Header=BB5_2 Depth=1
	stur	wzr, [x29, #-160]
	add	x0, x23, #1616
	sub	x1, x29, #160
	mov	w2, #4                          ; =0x4
	bl	_fc_kread
	ldur	s0, [x29, #-160]
	stur	s0, [x29, #-164]                ; 4-byte Folded Spill
	stur	wzr, [x29, #-160]
	add	x0, x23, #1620
	sub	x1, x29, #160
	mov	w2, #4                          ; =0x4
	bl	_fc_kread
	ldur	s0, [x29, #-160]
	str	s0, [sp, #168]                  ; 4-byte Folded Spill
	stur	wzr, [x29, #-160]
	add	x0, x23, #1624
	sub	x1, x29, #160
	mov	w2, #4                          ; =0x4
	bl	_fc_kread
	ldur	s0, [x29, #-160]
	str	s0, [sp, #164]                  ; 4-byte Folded Spill
	stur	wzr, [x29, #-160]
	add	x0, x23, #1640
	sub	x1, x29, #160
	mov	w2, #4                          ; =0x4
	bl	_fc_kread
	ldur	s10, [x29, #-160]
	stur	wzr, [x29, #-160]
	add	x0, x23, #1644
	sub	x1, x29, #160
	mov	w2, #4                          ; =0x4
	bl	_fc_kread
	ldur	s11, [x29, #-160]
	stur	wzr, [x29, #-160]
	add	x0, x23, #1648
	sub	x1, x29, #160
	mov	w2, #4                          ; =0x4
	bl	_fc_kread
	ldur	s9, [x29, #-160]
	stur	wzr, [x29, #-160]
	add	x0, x23, #1664
	sub	x1, x29, #160
	mov	w2, #4                          ; =0x4
	bl	_fc_kread
	ldur	s12, [x29, #-160]
	fcmp	s12, s8
	adrp	x21, _gRun@PAGE
	adrp	x23, _gBase@PAGE
	adrp	x24, _gBoxCount@PAGE
	adrp	x25, _gGnames@PAGE
	adrp	x27, _gTick@PAGE
	b.le	LBB5_42
; %bb.44:                               ;   in Loop: Header=BB5_2 Depth=1
	mov	w8, #1125515264                 ; =0x43160000
	fmov	s0, w8
	fcmp	s12, s0
	b.pl	LBB5_42
; %bb.45:                               ;   in Loop: Header=BB5_2 Depth=1
Lloh34:
	adrp	x8, _gScreenW@PAGE
Lloh35:
	ldr	d0, [x8, _gScreenW@PAGEOFF]
	str	d0, [sp, #88]                   ; 8-byte Folded Spill
Lloh36:
	adrp	x8, _gScreenH@PAGE
	str	s9, [sp, #152]                  ; 4-byte Folded Spill
Lloh37:
	ldr	d9, [x8, _gScreenH@PAGEOFF]
	fcvt	d0, s10
	ldr	d13, [sp, #56]                  ; 8-byte Folded Reload
	fmul	d0, d0, d13
	fcvt	s0, d0
	bl	___sincosf_stret
	fcvt	d10, s0
	fcvt	d14, s1
	fcvt	d0, s11
	fmul	d0, d0, d13
	fcvt	s0, d0
	bl	___sincosf_stret
	fcvt	d15, s0
	fcvt	d8, s1
	ldr	s0, [sp, #152]                  ; 4-byte Folded Reload
	fcvt	d0, s0
	fmul	d0, d0, d13
	fcvt	s0, d0
	bl	___sincosf_stret
	fcvt	d0, s0
	fcvt	d1, s1
	fmul	d2, d14, d8
	str	d2, [sp, #40]                   ; 8-byte Folded Spill
	fmul	d11, d14, d15
	fmul	d2, d10, d0
	fnmul	d3, d1, d15
	fmadd	d4, d2, d8, d3
	fmul	d3, d8, d1
	fmadd	d2, d2, d15, d3
	stp	d2, d4, [sp, #128]              ; 16-byte Folded Spill
	fnmul	d4, d0, d14
	fmul	d2, d10, d1
	fmul	d3, d15, d0
	fnmadd	d3, d2, d8, d3
	stp	d3, d4, [sp, #112]              ; 16-byte Folded Spill
	fnmul	d2, d2, d15
	fmov	d15, #1.00000000
	fmadd	d3, d8, d0, d2
	fmul	d0, d14, d1
	stp	d0, d3, [sp, #96]               ; 16-byte Folded Spill
	fcvt	d0, s12
	str	d0, [sp, #32]                   ; 8-byte Folded Spill
	fmul	d0, d0, d13
	fmov	d13, #0.50000000
	fmul	d0, d0, d13
	fcvt	s0, d0
	bl	_tanf
	fcvt	d12, s0
	fcmp	d9, #0.0
	fcsel	d0, d9, d15, gt
	ldr	d1, [sp, #88]                   ; 8-byte Folded Reload
	fdiv	d0, d1, d0
Lloh38:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.33@PAGE
Lloh39:
	ldr	x22, [x8, _OBJC_SELECTOR_REFERENCES_.33@PAGEOFF]
Lloh40:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_@PAGE
Lloh41:
	ldr	x8, [x8, _OBJC_SELECTOR_REFERENCES_@PAGEOFF]
	stp	xzr, x8, [sp, #144]             ; 16-byte Folded Spill
Lloh42:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.28@PAGE
Lloh43:
	ldr	x25, [x8, _OBJC_SELECTOR_REFERENCES_.28@PAGEOFF]
	fdiv	d14, d12, d0
	ldr	d0, [sp, #48]                   ; 8-byte Folded Reload
	fmul	d0, d9, d0
	stp	d0, d9, [sp, #64]               ; 16-byte Folded Spill
	ldr	d9, [sp, #40]                   ; 8-byte Folded Reload
LBB5_46:                                ;   Parent Loop BB5_2 Depth=1
                                        ; =>  This Inner Loop Header: Depth=2
	stur	xzr, [x29, #-160]
	sub	x1, x29, #160
	mov	x0, x28
	mov	w2, #8                          ; =0x8
	bl	_fc_kread
	ldur	x27, [x29, #-160]
	cmp	x26, x27, lsr #40
	b.ne	LBB5_61
; %bb.47:                               ;   in Loop: Header=BB5_46 Depth=2
	stur	wzr, [x29, #-160]
	add	x0, x27, #24
	sub	x1, x29, #160
	mov	w2, #4                          ; =0x4
	bl	_fc_kread
	ldur	w0, [x29, #-160]
	bl	_fname
	mov	x29, x29
	bl	_objc_retainAutoreleasedReturnValue
	mov	x20, x0
	mov	x1, x22
	bl	_objc_msgSend
	cbz	x0, LBB5_60
; %bb.48:                               ;   in Loop: Header=BB5_46 Depth=2
	mov	x0, x20
	ldr	x1, [sp, #152]                  ; 8-byte Folded Reload
	bl	_objc_msgSend
	mov	x29, x29
	bl	_objc_retainAutoreleasedReturnValue
	mov	x26, x0
	mov	x1, x25
Lloh44:
	adrp	x2, l__unnamed_cfstring_.44@PAGE
Lloh45:
	add	x2, x2, l__unnamed_cfstring_.44@PAGEOFF
	bl	_objc_msgSend
	cbz	w0, LBB5_50
; %bb.49:                               ;   in Loop: Header=BB5_46 Depth=2
	mov	x0, x26
	mov	x1, x25
Lloh46:
	adrp	x2, l__unnamed_cfstring_.47@PAGE
Lloh47:
	add	x2, x2, l__unnamed_cfstring_.47@PAGEOFF
	bl	_objc_msgSend
	tbnz	w0, #0, LBB5_52
LBB5_50:                                ;   in Loop: Header=BB5_46 Depth=2
	mov	x0, x26
	mov	x1, x25
Lloh48:
	adrp	x2, l__unnamed_cfstring_.50@PAGE
Lloh49:
	add	x2, x2, l__unnamed_cfstring_.50@PAGEOFF
	bl	_objc_msgSend
	tbnz	w0, #0, LBB5_52
; %bb.51:                               ;   in Loop: Header=BB5_46 Depth=2
	mov	x0, x26
	mov	x1, x25
Lloh50:
	adrp	x2, l__unnamed_cfstring_.53@PAGE
Lloh51:
	add	x2, x2, l__unnamed_cfstring_.53@PAGEOFF
	bl	_objc_msgSend
	cbz	w0, LBB5_57
LBB5_52:                                ;   in Loop: Header=BB5_46 Depth=2
	mov	x0, x26
	bl	_objc_release
LBB5_53:                                ;   in Loop: Header=BB5_46 Depth=2
	adrp	x9, _gCharN@PAGE
	ldr	w8, [x9, _gCharN@PAGEOFF]
	add	w8, w8, #1
	str	w8, [x9, _gCharN@PAGEOFF]
	stur	wzr, [x29, #-160]
	add	x0, x27, #384
	sub	x1, x29, #160
	mov	w2, #4                          ; =0x4
	bl	_fc_kread
	ldur	s8, [x29, #-160]
	stur	wzr, [x29, #-160]
	add	x0, x27, #388
	sub	x1, x29, #160
	mov	w2, #4                          ; =0x4
	bl	_fc_kread
	ldur	s15, [x29, #-160]
	stur	wzr, [x29, #-160]
	add	x0, x27, #392
	sub	x1, x29, #160
	mov	w2, #4                          ; =0x4
	bl	_fc_kread
	ldp	s1, s0, [x29, #-164]            ; 4-byte Folded Reload
	fsub	s1, s8, s1
	fcvt	d1, s1
	ldp	s3, s2, [sp, #164]              ; 8-byte Folded Reload
	fsub	s2, s15, s2
	fmov	d5, #1.00000000
	fcvt	d2, s2
	fsub	s0, s0, s3
	fcvt	d3, s0
	fmul	d0, d11, d2
	fmadd	d0, d1, d9, d0
	fmadd	d0, d3, d10, d0
	fcmp	d0, d5
	mov	w26, #16777214                  ; =0xfffffe
	b.ls	LBB5_59
; %bb.54:                               ;   in Loop: Header=BB5_46 Depth=2
	ldp	d4, d6, [sp, #104]              ; 16-byte Folded Reload
	fmul	d4, d4, d2
	fmadd	d4, d1, d6, d4
	ldr	d6, [sp, #96]                   ; 8-byte Folded Reload
	fmadd	d4, d3, d6, d4
	ldp	d7, d6, [sp, #128]              ; 16-byte Folded Reload
	fmul	d2, d7, d2
	fmadd	d1, d1, d6, d2
	ldr	d2, [sp, #120]                  ; 8-byte Folded Reload
	fmadd	d1, d3, d2, d1
	fdiv	d1, d1, d0
	fdiv	d1, d1, d12
	fdiv	d2, d4, d0
	fdiv	d2, d2, d14
	fabs	d3, d1
	fabs	d4, d2
	fcmp	d3, d5
	fccmp	d4, d5, #0, mi
	adrp	x24, _gBoxCount@PAGE
	b.pl	LBB5_60
; %bb.55:                               ;   in Loop: Header=BB5_46 Depth=2
	ldr	x10, [sp, #144]                 ; 8-byte Folded Reload
	cmp	w10, #511
	b.gt	LBB5_60
; %bb.56:                               ;   in Loop: Header=BB5_46 Depth=2
	fmaxnm	d0, d0, d5
	ldp	d3, d4, [sp, #64]               ; 16-byte Folded Reload
	fdiv	d0, d3, d0
	fmov	d3, #8.00000000
	fmaxnm	d0, d0, d3
	ldr	d3, [sp, #80]                   ; 8-byte Folded Reload
	fmul	d3, d0, d3
	fmsub	d2, d2, d13, d13
	fmul	d2, d4, d2
	fmadd	d1, d1, d13, d13
	ldr	d4, [sp, #88]                   ; 8-byte Folded Reload
	fmul	d1, d4, d1
	sxtw	x8, w10
Lloh52:
	adrp	x9, _gBoxes@PAGE
Lloh53:
	add	x9, x9, _gBoxes@PAGEOFF
	add	x8, x9, x8, lsl #5
	fmul	d4, d3, d13
	fsub	d1, d1, d4
	fsub	d2, d2, d0
	stp	d1, d2, [x8]
	add	w9, w10, #1
	stp	d3, d0, [x8, #16]
	mov	x8, x9
	str	x8, [sp, #144]                  ; 8-byte Folded Spill
	b	LBB5_60
LBB5_57:                                ;   in Loop: Header=BB5_46 Depth=2
	mov	x0, x26
	mov	x1, x25
Lloh54:
	adrp	x2, l__unnamed_cfstring_.56@PAGE
Lloh55:
	add	x2, x2, l__unnamed_cfstring_.56@PAGEOFF
	bl	_objc_msgSend
	mov	x24, x0
	mov	x0, x26
	bl	_objc_release
	cbnz	w24, LBB5_53
; %bb.58:                               ;   in Loop: Header=BB5_46 Depth=2
	mov	w26, #16777214                  ; =0xfffffe
LBB5_59:                                ;   in Loop: Header=BB5_46 Depth=2
	adrp	x24, _gBoxCount@PAGE
LBB5_60:                                ;   in Loop: Header=BB5_46 Depth=2
	mov	x0, x20
	bl	_objc_release
LBB5_61:                                ;   in Loop: Header=BB5_46 Depth=2
	add	x28, x28, #8
	subs	x19, x19, #1
	b.ne	LBB5_46
; %bb.62:                               ;   in Loop: Header=BB5_2 Depth=1
	ldr	x11, [sp, #144]                 ; 8-byte Folded Reload
	str	w11, [x24, _gBoxCount@PAGEOFF]
	adrp	x27, _gTick@PAGE
	ldr	w8, [x27, _gTick@PAGEOFF]
	mov	w9, #52429                      ; =0xcccd
	movk	w9, #52428, lsl #16
	mov	w10, #39320                     ; =0x9998
	movk	w10, #6553, lsl #16
	madd	w8, w8, w9, w10
	ror	w8, w8, #2
	mov	w9, #52429                      ; =0xcccd
	movk	w9, #3276, lsl #16
	cmp	w8, w9
	adrp	x25, _gGnames@PAGE
	fmov	s8, #20.00000000
	b.hs	LBB5_42
; %bb.63:                               ;   in Loop: Header=BB5_2 Depth=1
Lloh56:
	adrp	x8, _gCharN@PAGE
Lloh57:
	ldr	w8, [x8, _gCharN@PAGEOFF]
	ldr	d0, [sp, #32]                   ; 8-byte Folded Reload
	str	d0, [sp, #16]
	mov	x9, x11
	stp	x8, x9, [sp]
Lloh58:
	adrp	x0, l__unnamed_cfstring_.36@PAGE
Lloh59:
	add	x0, x0, l__unnamed_cfstring_.36@PAGEOFF
	b	LBB5_41
LBB5_64:                                ;   in Loop: Header=BB5_2 Depth=1
	ldr	w8, [x27, _gTick@PAGEOFF]
	mov	w9, #52429                      ; =0xcccd
	movk	w9, #52428, lsl #16
	mov	w10, #39320                     ; =0x9998
	movk	w10, #6553, lsl #16
	madd	w8, w8, w9, w10
	ror	w8, w8, #2
	mov	w9, #52428                      ; =0xcccc
	movk	w9, #3276, lsl #16
	cmp	w8, w9
	b.hi	LBB5_42
; %bb.65:                               ;   in Loop: Header=BB5_2 Depth=1
Lloh60:
	adrp	x0, l__unnamed_cfstring_.20@PAGE
Lloh61:
	add	x0, x0, l__unnamed_cfstring_.20@PAGEOFF
	b	LBB5_41
LBB5_66:                                ;   in Loop: Header=BB5_2 Depth=1
	mov	x21, x19
	adrp	x23, _gBase@PAGE
	b	LBB5_68
LBB5_67:                                ;   in Loop: Header=BB5_2 Depth=1
	adrp	x23, _gBase@PAGE
	str	x25, [x23, _gBase@PAGEOFF]
	mov	x21, x19
LBB5_68:                                ;   in Loop: Header=BB5_2 Depth=1
	adrp	x25, _gGnames@PAGE
	b	LBB5_19
LBB5_69:
	ldp	x29, x30, [sp, #336]            ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #320]            ; 16-byte Folded Reload
	ldp	x22, x21, [sp, #304]            ; 16-byte Folded Reload
	ldp	x24, x23, [sp, #288]            ; 16-byte Folded Reload
	ldp	x26, x25, [sp, #272]            ; 16-byte Folded Reload
	ldp	x28, x27, [sp, #256]            ; 16-byte Folded Reload
	ldp	d9, d8, [sp, #240]              ; 16-byte Folded Reload
	ldp	d11, d10, [sp, #224]            ; 16-byte Folded Reload
	ldp	d13, d12, [sp, #208]            ; 16-byte Folded Reload
	ldp	d15, d14, [sp, #192]            ; 16-byte Folded Reload
	add	sp, sp, #352
	retab
	.loh AdrpLdr	Lloh16, Lloh17
	.loh AdrpAdrp	Lloh14, Lloh16
	.loh AdrpLdr	Lloh14, Lloh15
	.loh AdrpAdrp	Lloh12, Lloh14
	.loh AdrpLdr	Lloh12, Lloh13
	.loh AdrpAdd	Lloh18, Lloh19
	.loh AdrpLdr	Lloh22, Lloh23
	.loh AdrpAdrp	Lloh20, Lloh22
	.loh AdrpLdr	Lloh20, Lloh21
	.loh AdrpAdd	Lloh24, Lloh25
	.loh AdrpAdd	Lloh26, Lloh27
	.loh AdrpAdd	Lloh28, Lloh29
	.loh AdrpAdd	Lloh30, Lloh31
	.loh AdrpAdd	Lloh32, Lloh33
	.loh AdrpLdr	Lloh42, Lloh43
	.loh AdrpLdr	Lloh40, Lloh41
	.loh AdrpAdrp	Lloh38, Lloh40
	.loh AdrpLdr	Lloh38, Lloh39
	.loh AdrpLdr	Lloh36, Lloh37
	.loh AdrpAdrp	Lloh34, Lloh36
	.loh AdrpLdr	Lloh34, Lloh35
	.loh AdrpAdd	Lloh44, Lloh45
	.loh AdrpAdd	Lloh46, Lloh47
	.loh AdrpAdd	Lloh48, Lloh49
	.loh AdrpAdd	Lloh50, Lloh51
	.loh AdrpAdd	Lloh52, Lloh53
	.loh AdrpAdd	Lloh54, Lloh55
	.loh AdrpAdd	Lloh58, Lloh59
	.loh AdrpLdr	Lloh56, Lloh57
	.loh AdrpAdd	Lloh60, Lloh61
	.cfi_endproc
                                        ; -- End function
	.section	__TEXT,__literal8,8byte_literals
	.p2align	3, 0x0                          ; -- Begin function __vkesp_session_block_invoke
lCPI6_0:
	.quad	0x412e848000000000              ; double 1.0E+6
	.section	__TEXT,__text,regular,pure_instructions
	.p2align	2
___vkesp_session_block_invoke:          ; @__vkesp_session_block_invoke
Lfunc_begin0:
	.cfi_startproc
	.cfi_personality 155, ___objc_personality_v0
	.cfi_lsda 16, Lexception0
; %bb.0:
	pacibsp
	stp	x28, x27, [sp, #-96]!           ; 16-byte Folded Spill
	stp	x26, x25, [sp, #16]             ; 16-byte Folded Spill
	stp	x24, x23, [sp, #32]             ; 16-byte Folded Spill
	stp	x22, x21, [sp, #48]             ; 16-byte Folded Spill
	stp	x20, x19, [sp, #64]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #80]             ; 16-byte Folded Spill
	add	x29, sp, #80
	mov	w9, #16720                      ; =0x4150
Lloh62:
	adrp	x17, l___chkstk_darwin$auth_ptr$ia$0$addr@PAGE
Lloh63:
	add	x17, x17, l___chkstk_darwin$auth_ptr$ia$0$addr@PAGEOFF
	ldr	x16, [x17]
	blraa	x16, x17
	sub	sp, sp, #4, lsl #12             ; =16384
	sub	sp, sp, #336
	.cfi_def_cfa w29, 16
	.cfi_offset w30, -8
	.cfi_offset w29, -16
	.cfi_offset w19, -24
	.cfi_offset w20, -32
	.cfi_offset w21, -40
	.cfi_offset w22, -48
	.cfi_offset w23, -56
	.cfi_offset w24, -64
	.cfi_offset w25, -72
	.cfi_offset w26, -80
	.cfi_offset w27, -88
	.cfi_offset w28, -96
Lloh64:
	adrp	x8, ___stack_chk_guard@GOTPAGE
Lloh65:
	ldr	x8, [x8, ___stack_chk_guard@GOTPAGEOFF]
Lloh66:
	ldr	x8, [x8]
	stur	x8, [x29, #-96]
Lloh67:
	adrp	x8, _gBoxCount@PAGE
Lloh68:
	ldr	w10, [x8, _gBoxCount@PAGEOFF]
	bic	w8, w10, w10, asr #31
	cmp	w8, #512
	mov	w9, #512                        ; =0x200
	csel	w19, w8, w9, lt
	str	w10, [sp, #52]                  ; 4-byte Folded Spill
	cmp	w10, #1
	b.lt	LBB6_2
; %bb.1:
	sub	w8, w19, #1
	ubfiz	x8, x8, #5, #32
Lloh69:
	adrp	x1, _gBoxes@PAGE
Lloh70:
	add	x1, x1, _gBoxes@PAGEOFF
	add	x0, sp, #192
	add	x2, x8, #32
	bl	_memcpy
LBB6_2:
	str	x19, [sp, #64]                  ; 8-byte Folded Spill
Lloh71:
	adrp	x8, _gWin@PAGE
Lloh72:
	ldr	x8, [x8, _gWin@PAGEOFF]
	cbnz	x8, LBB6_68
; %bb.3:
Lloh73:
	adrp	x8, _OBJC_CLASSLIST_REFERENCES_$_.57@PAGE
Lloh74:
	ldr	x0, [x8, _OBJC_CLASSLIST_REFERENCES_$_.57@PAGEOFF]
Lloh75:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.59@PAGE
Lloh76:
	ldr	x1, [x8, _OBJC_SELECTOR_REFERENCES_.59@PAGEOFF]
Ltmp0:
	bl	_objc_msgSend
	mov	x29, x29
	bl	_objc_retainAutoreleasedReturnValue
Ltmp1:
; %bb.4:
	mov	x19, x0
Lloh77:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.61@PAGE
Lloh78:
	ldr	x20, [x8, _OBJC_SELECTOR_REFERENCES_.61@PAGEOFF]
Ltmp2:
	mov	x1, x20
	bl	_objc_msgSend
Ltmp3:
; %bb.5:
	adrp	x8, _gScreenW@PAGE
	str	d2, [x8, _gScreenW@PAGEOFF]
Ltmp4:
	mov	x0, x19
	mov	x1, x20
	bl	_objc_msgSend
Ltmp5:
; %bb.6:
	stp	x20, x19, [sp, #32]             ; 16-byte Folded Spill
Lloh79:
	adrp	x8, _gScreenH@PAGE
	str	d3, [x8, _gScreenH@PAGEOFF]
	movi.2d	v0, #0000000000000000
	stp	q0, q0, [sp, #128]
	stp	q0, q0, [sp, #160]
Lloh80:
	adrp	x8, _OBJC_CLASSLIST_REFERENCES_$_.112@PAGE
Lloh81:
	ldr	x0, [x8, _OBJC_CLASSLIST_REFERENCES_$_.112@PAGEOFF]
Lloh82:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.114@PAGE
Lloh83:
	ldr	x1, [x8, _OBJC_SELECTOR_REFERENCES_.114@PAGEOFF]
Ltmp7:
	bl	_objc_msgSend
	mov	x29, x29
	bl	_objc_retainAutoreleasedReturnValue
Ltmp8:
; %bb.7:
	mov	x19, x0
Lloh84:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.116@PAGE
Lloh85:
	ldr	x1, [x8, _OBJC_SELECTOR_REFERENCES_.116@PAGEOFF]
Ltmp9:
	bl	_objc_msgSend
	mov	x29, x29
	bl	_objc_retainAutoreleasedReturnValue
Ltmp10:
; %bb.8:
	mov	x28, x0
	mov	x0, x19
	bl	_objc_release
Lloh86:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.118@PAGE
Lloh87:
	ldr	x1, [x8, _OBJC_SELECTOR_REFERENCES_.118@PAGEOFF]
Ltmp11:
	add	x2, sp, #128
	sub	x3, x29, #224
	mov	x0, x28
	str	x1, [sp, #56]                   ; 8-byte Folded Spill
	mov	w4, #16                         ; =0x10
	bl	_objc_msgSend
Ltmp12:
; %bb.9:
	mov	x24, x0
	cbz	x0, LBB6_35
; %bb.10:
	str	xzr, [sp, #80]                  ; 8-byte Folded Spill
	ldr	x8, [sp, #144]
	ldr	x22, [x8]
Lloh88:
	adrp	x8, _UIWindowSceneSessionRoleApplication@GOTPAGE
Lloh89:
	ldr	x8, [x8, _UIWindowSceneSessionRoleApplication@GOTPAGEOFF]
	mov	w9, #-1                         ; =0xffffffff
	str	w9, [sp, #124]                  ; 4-byte Folded Spill
Lloh90:
	ldr	x8, [x8]
	str	x8, [sp, #72]                   ; 8-byte Folded Spill
	adrp	x25, _OBJC_CLASSLIST_REFERENCES_$_.119@PAGE
LBB6_11:                                ; =>This Loop Header: Depth=1
                                        ;     Child Loop BB6_12 Depth 2
	mov	x26, #0                         ; =0x0
Lloh91:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.121@PAGE
Lloh92:
	ldr	x9, [x8, _OBJC_SELECTOR_REFERENCES_.121@PAGEOFF]
Lloh93:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.123@PAGE
Lloh94:
	ldr	x8, [x8, _OBJC_SELECTOR_REFERENCES_.123@PAGEOFF]
	stp	x8, x9, [sp, #104]              ; 16-byte Folded Spill
Lloh95:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.125@PAGE
Lloh96:
	ldr	x9, [x8, _OBJC_SELECTOR_REFERENCES_.125@PAGEOFF]
Lloh97:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.127@PAGE
Lloh98:
	ldr	x8, [x8, _OBJC_SELECTOR_REFERENCES_.127@PAGEOFF]
	stp	x8, x9, [sp, #88]               ; 16-byte Folded Spill
LBB6_12:                                ;   Parent Loop BB6_11 Depth=1
                                        ; =>  This Inner Loop Header: Depth=2
	ldr	x8, [sp, #144]
	ldr	x8, [x8]
	cmp	x8, x22
	b.eq	LBB6_14
; %bb.13:                               ;   in Loop: Header=BB6_12 Depth=2
Ltmp13:
	mov	x0, x28
	bl	_objc_enumerationMutation
Ltmp14:
LBB6_14:                                ;   in Loop: Header=BB6_12 Depth=2
	ldr	x8, [sp, #136]
	ldr	x21, [x8, x26, lsl #3]
	ldr	x0, [x25, _OBJC_CLASSLIST_REFERENCES_$_.119@PAGEOFF]
Ltmp15:
	bl	_objc_opt_class
	mov	x1, x0
Ltmp16:
; %bb.15:                               ;   in Loop: Header=BB6_12 Depth=2
Ltmp17:
	mov	x0, x21
	bl	_objc_opt_isKindOfClass
Ltmp18:
; %bb.16:                               ;   in Loop: Header=BB6_12 Depth=2
	tbz	w0, #0, LBB6_27
; %bb.17:                               ;   in Loop: Header=BB6_12 Depth=2
Ltmp19:
	mov	x0, x21
	ldr	x1, [sp, #112]                  ; 8-byte Folded Reload
	bl	_objc_msgSend
Ltmp20:
; %bb.18:                               ;   in Loop: Header=BB6_12 Depth=2
	cmp	x0, #0
	cset	w27, eq
Ltmp21:
	mov	x0, x21
	ldr	x1, [sp, #104]                  ; 8-byte Folded Reload
	bl	_objc_msgSend
	mov	x29, x29
	bl	_objc_retainAutoreleasedReturnValue
Ltmp22:
; %bb.19:                               ;   in Loop: Header=BB6_12 Depth=2
Ltmp23:
	mov	x23, x0
	ldr	x1, [sp, #96]                   ; 8-byte Folded Reload
	bl	_objc_msgSend
	mov	x29, x29
	bl	_objc_retainAutoreleasedReturnValue
Ltmp24:
; %bb.20:                               ;   in Loop: Header=BB6_12 Depth=2
Ltmp25:
	mov	x20, x0
	ldr	x1, [sp, #88]                   ; 8-byte Folded Reload
	ldr	x2, [sp, #72]                   ; 8-byte Folded Reload
	bl	_objc_msgSend
Ltmp26:
; %bb.21:                               ;   in Loop: Header=BB6_12 Depth=2
	mov	x19, x28
	cmp	w0, #0
	mov	w8, #2                          ; =0x2
	csel	w28, w8, wzr, ne
Ltmp28:
	mov	x0, x20
	bl	_objc_release
Ltmp29:
; %bb.22:                               ;   in Loop: Header=BB6_12 Depth=2
Ltmp30:
	mov	x0, x23
	bl	_objc_release
Ltmp31:
; %bb.23:                               ;   in Loop: Header=BB6_12 Depth=2
	orr	w23, w28, w27
	ldr	w8, [sp, #124]                  ; 4-byte Folded Reload
	cmp	w23, w8
	b.le	LBB6_26
; %bb.24:                               ;   in Loop: Header=BB6_12 Depth=2
	mov	x0, x21
	bl	_objc_retain
	mov	x20, x0
Ltmp32:
	ldr	x0, [sp, #80]                   ; 8-byte Folded Reload
	bl	_objc_release
Ltmp33:
; %bb.25:                               ;   in Loop: Header=BB6_12 Depth=2
	str	w23, [sp, #124]                 ; 4-byte Folded Spill
	str	x20, [sp, #80]                  ; 8-byte Folded Spill
LBB6_26:                                ;   in Loop: Header=BB6_12 Depth=2
	mov	x28, x19
LBB6_27:                                ;   in Loop: Header=BB6_12 Depth=2
	add	x26, x26, #1
	cmp	x24, x26
	b.ne	LBB6_12
; %bb.28:                               ;   in Loop: Header=BB6_11 Depth=1
Ltmp34:
	add	x2, sp, #128
	sub	x3, x29, #224
	mov	x0, x28
	ldr	x1, [sp, #56]                   ; 8-byte Folded Reload
	mov	w4, #16                         ; =0x10
	bl	_objc_msgSend
Ltmp35:
; %bb.29:                               ;   in Loop: Header=BB6_11 Depth=1
	mov	x24, x0
	cbnz	x0, LBB6_11
; %bb.30:
Ltmp37:
	mov	x0, x28
	bl	_objc_release
Ltmp38:
; %bb.31:
	ldr	x8, [sp, #80]                   ; 8-byte Folded Reload
	cbz	x8, LBB6_36
; %bb.32:
Lloh99:
	adrp	x8, _OBJC_CLASSLIST_REFERENCES_$_.62@PAGE
Lloh100:
	ldr	x0, [x8, _OBJC_CLASSLIST_REFERENCES_$_.62@PAGEOFF]
Ltmp39:
	bl	_objc_alloc
Ltmp40:
; %bb.33:
Lloh101:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.64@PAGE
Lloh102:
	ldr	x1, [x8, _OBJC_SELECTOR_REFERENCES_.64@PAGEOFF]
Ltmp41:
	ldr	x2, [sp, #80]                   ; 8-byte Folded Reload
	bl	_objc_msgSend
Ltmp42:
; %bb.34:
	mov	w20, #1                         ; =0x1
	b	LBB6_40
LBB6_35:
Ltmp43:
	mov	x0, x28
	bl	_objc_release
Ltmp44:
LBB6_36:
Lloh103:
	adrp	x8, _OBJC_CLASSLIST_REFERENCES_$_.62@PAGE
Lloh104:
	ldr	x0, [x8, _OBJC_CLASSLIST_REFERENCES_$_.62@PAGEOFF]
Ltmp45:
	bl	_objc_alloc
Ltmp46:
; %bb.37:
Ltmp47:
	mov	x19, x0
	ldp	x1, x0, [sp, #32]               ; 16-byte Folded Reload
	bl	_objc_msgSend
Ltmp48:
; %bb.38:
Lloh105:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.66@PAGE
Lloh106:
	ldr	x1, [x8, _OBJC_SELECTOR_REFERENCES_.66@PAGEOFF]
Ltmp49:
	mov	x0, x19
	bl	_objc_msgSend
Ltmp50:
; %bb.39:
	str	xzr, [sp, #80]                  ; 8-byte Folded Spill
	mov	w20, #0                         ; =0x0
LBB6_40:
	adrp	x9, _gWin@PAGE
	ldr	x8, [x9, _gWin@PAGEOFF]
	str	x0, [x9, _gWin@PAGEOFF]
Ltmp51:
	mov	x0, x8
	bl	_objc_release
Ltmp52:
; %bb.41:
Ltmp53:
	ldp	x1, x0, [sp, #32]               ; 16-byte Folded Reload
	bl	_objc_msgSend
Ltmp54:
; %bb.42:
Lloh107:
	adrp	x8, _gWin@PAGE
Lloh108:
	ldr	x0, [x8, _gWin@PAGEOFF]
Lloh109:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.68@PAGE
Lloh110:
	ldr	x1, [x8, _OBJC_SELECTOR_REFERENCES_.68@PAGEOFF]
Ltmp55:
	bl	_objc_msgSend
Ltmp56:
; %bb.43:
Lloh111:
	adrp	x8, _gWin@PAGE
Lloh112:
	ldr	x0, [x8, _gWin@PAGEOFF]
Lloh113:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.70@PAGE
Lloh114:
	ldr	x1, [x8, _OBJC_SELECTOR_REFERENCES_.70@PAGEOFF]
Ltmp57:
Lloh115:
	adrp	x8, lCPI6_0@PAGE
Lloh116:
	ldr	d0, [x8, lCPI6_0@PAGEOFF]
	bl	_objc_msgSend
Ltmp58:
; %bb.44:
	adrp	x23, _OBJC_CLASSLIST_REFERENCES_$_.71@PAGE
	ldr	x0, [x23, _OBJC_CLASSLIST_REFERENCES_$_.71@PAGEOFF]
Lloh117:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.73@PAGE
Lloh118:
	ldr	x21, [x8, _OBJC_SELECTOR_REFERENCES_.73@PAGEOFF]
Ltmp59:
	mov	x1, x21
	bl	_objc_msgSend
	mov	x29, x29
	bl	_objc_retainAutoreleasedReturnValue
Ltmp60:
; %bb.45:
	mov	x19, x0
Lloh119:
	adrp	x8, _gWin@PAGE
Lloh120:
	ldr	x0, [x8, _gWin@PAGEOFF]
Lloh121:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.75@PAGE
Lloh122:
	ldr	x1, [x8, _OBJC_SELECTOR_REFERENCES_.75@PAGEOFF]
Ltmp61:
	mov	x2, x19
	bl	_objc_msgSend
Ltmp62:
; %bb.46:
Ltmp63:
	mov	x0, x19
	bl	_objc_release
Ltmp64:
; %bb.47:
Lloh123:
	adrp	x8, _gWin@PAGE
Lloh124:
	ldr	x0, [x8, _gWin@PAGEOFF]
Lloh125:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.77@PAGE
Lloh126:
	ldr	x1, [x8, _OBJC_SELECTOR_REFERENCES_.77@PAGEOFF]
Ltmp65:
	mov	w2, #0                          ; =0x0
	bl	_objc_msgSend
Ltmp66:
; %bb.48:
Lloh127:
	adrp	x8, _OBJC_CLASSLIST_REFERENCES_$_.78@PAGE
Lloh128:
	ldr	x0, [x8, _OBJC_CLASSLIST_REFERENCES_$_.78@PAGEOFF]
Lloh129:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.80@PAGE
Lloh130:
	ldr	x19, [x8, _OBJC_SELECTOR_REFERENCES_.80@PAGEOFF]
Ltmp67:
	mov	x1, x19
	bl	_objc_msgSend
	mov	x29, x29
	bl	_objc_retainAutoreleasedReturnValue
Ltmp68:
; %bb.49:
	adrp	x9, _gLayer@PAGE
	ldr	x8, [x9, _gLayer@PAGEOFF]
	str	x0, [x9, _gLayer@PAGEOFF]
Ltmp69:
	mov	x0, x8
	bl	_objc_release
Ltmp70:
; %bb.50:
	ldr	x0, [x23, _OBJC_CLASSLIST_REFERENCES_$_.71@PAGEOFF]
Ltmp71:
	mov	x1, x21
	bl	_objc_msgSend
	mov	x29, x29
	bl	_objc_retainAutoreleasedReturnValue
Ltmp72:
; %bb.51:
Ltmp73:
	mov	x22, x0
	bl	_objc_retainAutorelease
Ltmp74:
; %bb.52:
Lloh131:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.82@PAGE
Lloh132:
	ldr	x21, [x8, _OBJC_SELECTOR_REFERENCES_.82@PAGEOFF]
Ltmp75:
	mov	x0, x22
	mov	x1, x21
	bl	_objc_msgSend
Ltmp76:
; %bb.53:
	mov	x2, x0
Lloh133:
	adrp	x8, _gLayer@PAGE
Lloh134:
	ldr	x0, [x8, _gLayer@PAGEOFF]
Lloh135:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.84@PAGE
Lloh136:
	ldr	x1, [x8, _OBJC_SELECTOR_REFERENCES_.84@PAGEOFF]
Ltmp77:
	bl	_objc_msgSend
Ltmp78:
; %bb.54:
Ltmp79:
	mov	x0, x22
	bl	_objc_release
Ltmp80:
; %bb.55:
	ldr	x0, [x23, _OBJC_CLASSLIST_REFERENCES_$_.71@PAGEOFF]
Lloh137:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.86@PAGE
Lloh138:
	ldr	x1, [x8, _OBJC_SELECTOR_REFERENCES_.86@PAGEOFF]
Ltmp81:
	bl	_objc_msgSend
	mov	x29, x29
	bl	_objc_retainAutoreleasedReturnValue
Ltmp82:
; %bb.56:
Ltmp83:
	mov	x22, x0
	bl	_objc_retainAutorelease
Ltmp84:
; %bb.57:
Ltmp85:
	mov	x0, x22
	mov	x1, x21
	bl	_objc_msgSend
Ltmp86:
; %bb.58:
	mov	x2, x0
Lloh139:
	adrp	x8, _gLayer@PAGE
Lloh140:
	ldr	x0, [x8, _gLayer@PAGEOFF]
Lloh141:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.88@PAGE
Lloh142:
	ldr	x1, [x8, _OBJC_SELECTOR_REFERENCES_.88@PAGEOFF]
Ltmp87:
	bl	_objc_msgSend
Ltmp88:
; %bb.59:
Ltmp89:
	mov	x0, x22
	bl	_objc_release
Ltmp90:
; %bb.60:
Lloh143:
	adrp	x8, _gLayer@PAGE
Lloh144:
	ldr	x0, [x8, _gLayer@PAGEOFF]
Lloh145:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.90@PAGE
Lloh146:
	ldr	x1, [x8, _OBJC_SELECTOR_REFERENCES_.90@PAGEOFF]
Ltmp91:
	fmov	d0, #2.00000000
	bl	_objc_msgSend
Ltmp92:
; %bb.61:
Lloh147:
	adrp	x8, _gWin@PAGE
Lloh148:
	ldr	x0, [x8, _gWin@PAGEOFF]
Ltmp93:
	mov	x1, x19
	bl	_objc_msgSend
	mov	x29, x29
	bl	_objc_retainAutoreleasedReturnValue
Ltmp94:
; %bb.62:
	mov	x19, x0
Lloh149:
	adrp	x8, _gLayer@PAGE
Lloh150:
	ldr	x2, [x8, _gLayer@PAGEOFF]
Lloh151:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.92@PAGE
Lloh152:
	ldr	x1, [x8, _OBJC_SELECTOR_REFERENCES_.92@PAGEOFF]
Ltmp95:
	bl	_objc_msgSend
Ltmp96:
; %bb.63:
Ltmp97:
	mov	x0, x19
	bl	_objc_release
Ltmp98:
; %bb.64:
Lloh153:
	adrp	x8, _gWin@PAGE
Lloh154:
	ldr	x0, [x8, _gWin@PAGEOFF]
Lloh155:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.94@PAGE
Lloh156:
	ldr	x1, [x8, _OBJC_SELECTOR_REFERENCES_.94@PAGEOFF]
Ltmp99:
	mov	w2, #0                          ; =0x0
	bl	_objc_msgSend
Ltmp100:
; %bb.65:
Lloh157:
	adrp	x8, _gScreenW@PAGE
Lloh158:
	ldr	d0, [x8, _gScreenW@PAGEOFF]
Lloh159:
	adrp	x8, _gScreenH@PAGE
Lloh160:
	ldr	d1, [x8, _gScreenH@PAGEOFF]
Ltmp101:
	stp	d0, d1, [sp, #8]
	str	x20, [sp]
Lloh161:
	adrp	x0, l__unnamed_cfstring_.97@PAGE
Lloh162:
	add	x0, x0, l__unnamed_cfstring_.97@PAGEOFF
	bl	_rl_log
Ltmp102:
; %bb.66:
Ltmp104:
	ldr	x0, [sp, #80]                   ; 8-byte Folded Reload
	bl	_objc_release
Ltmp105:
; %bb.67:
Ltmp106:
	ldr	x0, [sp, #40]                   ; 8-byte Folded Reload
	bl	_objc_release
Ltmp107:
LBB6_68:
	adrp	x23, _OBJC_CLASSLIST_REFERENCES_$_.98@PAGE
	ldr	x0, [x23, _OBJC_CLASSLIST_REFERENCES_$_.98@PAGEOFF]
Lloh163:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.100@PAGE
Lloh164:
	ldr	x1, [x8, _OBJC_SELECTOR_REFERENCES_.100@PAGEOFF]
Ltmp108:
	bl	_objc_msgSend
	mov	x29, x29
	bl	_objc_retainAutoreleasedReturnValue
Ltmp109:
; %bb.69:
	mov	x19, x0
	ldr	w8, [sp, #52]                   ; 4-byte Folded Reload
	cmp	w8, #1
	b.lt	LBB6_75
; %bb.70:
Lloh165:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.102@PAGE
Lloh166:
	ldr	x20, [x8, _OBJC_SELECTOR_REFERENCES_.102@PAGEOFF]
Lloh167:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.104@PAGE
Lloh168:
	ldr	x21, [x8, _OBJC_SELECTOR_REFERENCES_.104@PAGEOFF]
	add	x8, sp, #192
	add	x24, x8, #16
LBB6_71:                                ; =>This Inner Loop Header: Depth=1
	ldr	x0, [x23, _OBJC_CLASSLIST_REFERENCES_$_.98@PAGEOFF]
	ldp	d0, d1, [x24, #-16]
	ldp	d2, d3, [x24]
Ltmp110:
	mov	x1, x20
	bl	_objc_msgSend
	mov	x29, x29
	bl	_objc_retainAutoreleasedReturnValue
Ltmp111:
; %bb.72:                               ;   in Loop: Header=BB6_71 Depth=1
Ltmp112:
	mov	x22, x0
	mov	x0, x19
	mov	x1, x21
	mov	x2, x22
	bl	_objc_msgSend
Ltmp113:
; %bb.73:                               ;   in Loop: Header=BB6_71 Depth=1
Ltmp115:
	mov	x0, x22
	bl	_objc_release
Ltmp116:
; %bb.74:                               ;   in Loop: Header=BB6_71 Depth=1
	add	x24, x24, #32
	ldr	x8, [sp, #64]                   ; 8-byte Folded Reload
	subs	x8, x8, #1
	str	x8, [sp, #64]                   ; 8-byte Folded Spill
	b.ne	LBB6_71
LBB6_75:
Ltmp117:
	mov	x0, x19
	bl	_objc_retainAutorelease
Ltmp118:
; %bb.76:
Lloh169:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.106@PAGE
Lloh170:
	ldr	x1, [x8, _OBJC_SELECTOR_REFERENCES_.106@PAGEOFF]
Ltmp119:
	mov	x0, x19
	bl	_objc_msgSend
Ltmp120:
; %bb.77:
	mov	x2, x0
Lloh171:
	adrp	x8, _gLayer@PAGE
Lloh172:
	ldr	x0, [x8, _gLayer@PAGEOFF]
Lloh173:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.108@PAGE
Lloh174:
	ldr	x1, [x8, _OBJC_SELECTOR_REFERENCES_.108@PAGEOFF]
Ltmp121:
	bl	_objc_msgSend
Ltmp122:
; %bb.78:
Lloh175:
	adrp	x8, _gWin@PAGE
Lloh176:
	ldr	x0, [x8, _gWin@PAGEOFF]
Lloh177:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.94@PAGE
Lloh178:
	ldr	x1, [x8, _OBJC_SELECTOR_REFERENCES_.94@PAGEOFF]
Ltmp123:
	mov	w2, #0                          ; =0x0
	bl	_objc_msgSend
Ltmp124:
; %bb.79:
Ltmp133:
	mov	x0, x19
	bl	_objc_release
Ltmp134:
LBB6_80:
	ldur	x8, [x29, #-96]
Lloh179:
	adrp	x9, ___stack_chk_guard@GOTPAGE
Lloh180:
	ldr	x9, [x9, ___stack_chk_guard@GOTPAGEOFF]
Lloh181:
	ldr	x9, [x9]
	cmp	x9, x8
	b.ne	LBB6_82
; %bb.81:
	add	sp, sp, #4, lsl #12             ; =16384
	add	sp, sp, #336
	ldp	x29, x30, [sp, #80]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #64]             ; 16-byte Folded Reload
	ldp	x22, x21, [sp, #48]             ; 16-byte Folded Reload
	ldp	x24, x23, [sp, #32]             ; 16-byte Folded Reload
	ldp	x26, x25, [sp, #16]             ; 16-byte Folded Reload
	ldp	x28, x27, [sp], #96             ; 16-byte Folded Reload
	retab
LBB6_82:
	bl	___stack_chk_fail
LBB6_83:
Ltmp6:
	b	LBB6_89
LBB6_84:
Ltmp125:
	b	LBB6_89
LBB6_85:
Ltmp36:
	b	LBB6_89
LBB6_86:
Ltmp103:
	b	LBB6_89
LBB6_87:
Ltmp114:
	b	LBB6_89
LBB6_88:
Ltmp27:
LBB6_89:
	mov	x19, x0
	cmp	w1, #1
	b.ne	LBB6_96
; %bb.90:
	mov	x0, x19
	bl	_objc_begin_catch
Ltmp126:
	; InlineAsm Start
	mov	x29, x29	; marker for objc_retainAutoreleaseReturnValue
	; InlineAsm End
Ltmp127:
; %bb.91:
	bl	_objc_retainAutoreleasedReturnValue
	mov	x19, x0
Ltmp128:
	str	x0, [sp]
Lloh182:
	adrp	x0, l__unnamed_cfstring_.111@PAGE
Lloh183:
	add	x0, x0, l__unnamed_cfstring_.111@PAGEOFF
	bl	_rl_log
Ltmp129:
; %bb.92:
Ltmp131:
	mov	x0, x19
	bl	_objc_release
Ltmp132:
; %bb.93:
	bl	_objc_end_catch
	b	LBB6_80
LBB6_94:
Ltmp130:
	mov	x19, x0
	bl	_objc_end_catch
	b	LBB6_96
LBB6_95:
Ltmp135:
	mov	x19, x0
LBB6_96:
	mov	x0, x19
	bl	__Unwind_Resume
	.loh AdrpLdr	Lloh67, Lloh68
	.loh AdrpLdrGotLdr	Lloh64, Lloh65, Lloh66
	.loh AdrpAdd	Lloh69, Lloh70
	.loh AdrpLdr	Lloh71, Lloh72
	.loh AdrpLdr	Lloh75, Lloh76
	.loh AdrpAdrp	Lloh73, Lloh75
	.loh AdrpLdr	Lloh73, Lloh74
	.loh AdrpLdr	Lloh77, Lloh78
	.loh AdrpLdr	Lloh82, Lloh83
	.loh AdrpAdrp	Lloh80, Lloh82
	.loh AdrpLdr	Lloh80, Lloh81
	.loh AdrpAdrp	Lloh79, Lloh80
	.loh AdrpLdr	Lloh84, Lloh85
	.loh AdrpLdr	Lloh86, Lloh87
	.loh AdrpLdrGotLdr	Lloh88, Lloh89, Lloh90
	.loh AdrpLdr	Lloh97, Lloh98
	.loh AdrpAdrp	Lloh95, Lloh97
	.loh AdrpLdr	Lloh95, Lloh96
	.loh AdrpLdr	Lloh93, Lloh94
	.loh AdrpAdrp	Lloh91, Lloh93
	.loh AdrpLdr	Lloh91, Lloh92
	.loh AdrpLdr	Lloh99, Lloh100
	.loh AdrpLdr	Lloh101, Lloh102
	.loh AdrpLdr	Lloh103, Lloh104
	.loh AdrpLdr	Lloh105, Lloh106
	.loh AdrpLdr	Lloh109, Lloh110
	.loh AdrpAdrp	Lloh107, Lloh109
	.loh AdrpLdr	Lloh107, Lloh108
	.loh AdrpLdr	Lloh115, Lloh116
	.loh AdrpAdrp	Lloh113, Lloh115
	.loh AdrpLdr	Lloh113, Lloh114
	.loh AdrpAdrp	Lloh111, Lloh113
	.loh AdrpLdr	Lloh111, Lloh112
	.loh AdrpLdr	Lloh117, Lloh118
	.loh AdrpLdr	Lloh121, Lloh122
	.loh AdrpAdrp	Lloh119, Lloh121
	.loh AdrpLdr	Lloh119, Lloh120
	.loh AdrpLdr	Lloh125, Lloh126
	.loh AdrpAdrp	Lloh123, Lloh125
	.loh AdrpLdr	Lloh123, Lloh124
	.loh AdrpLdr	Lloh129, Lloh130
	.loh AdrpAdrp	Lloh127, Lloh129
	.loh AdrpLdr	Lloh127, Lloh128
	.loh AdrpLdr	Lloh131, Lloh132
	.loh AdrpLdr	Lloh135, Lloh136
	.loh AdrpAdrp	Lloh133, Lloh135
	.loh AdrpLdr	Lloh133, Lloh134
	.loh AdrpLdr	Lloh137, Lloh138
	.loh AdrpLdr	Lloh141, Lloh142
	.loh AdrpAdrp	Lloh139, Lloh141
	.loh AdrpLdr	Lloh139, Lloh140
	.loh AdrpLdr	Lloh145, Lloh146
	.loh AdrpAdrp	Lloh143, Lloh145
	.loh AdrpLdr	Lloh143, Lloh144
	.loh AdrpLdr	Lloh147, Lloh148
	.loh AdrpLdr	Lloh151, Lloh152
	.loh AdrpAdrp	Lloh149, Lloh151
	.loh AdrpLdr	Lloh149, Lloh150
	.loh AdrpLdr	Lloh155, Lloh156
	.loh AdrpAdrp	Lloh153, Lloh155
	.loh AdrpLdr	Lloh153, Lloh154
	.loh AdrpAdd	Lloh161, Lloh162
	.loh AdrpLdr	Lloh159, Lloh160
	.loh AdrpAdrp	Lloh157, Lloh159
	.loh AdrpLdr	Lloh157, Lloh158
	.loh AdrpLdr	Lloh163, Lloh164
	.loh AdrpLdr	Lloh167, Lloh168
	.loh AdrpAdrp	Lloh165, Lloh167
	.loh AdrpLdr	Lloh165, Lloh166
	.loh AdrpLdr	Lloh169, Lloh170
	.loh AdrpLdr	Lloh173, Lloh174
	.loh AdrpAdrp	Lloh171, Lloh173
	.loh AdrpLdr	Lloh171, Lloh172
	.loh AdrpLdr	Lloh177, Lloh178
	.loh AdrpAdrp	Lloh175, Lloh177
	.loh AdrpLdr	Lloh175, Lloh176
	.loh AdrpLdrGotLdr	Lloh179, Lloh180, Lloh181
	.loh AdrpAdd	Lloh182, Lloh183
	.loh AdrpAdd	Lloh62, Lloh63
Lfunc_end0:
	.cfi_endproc
	.section	__TEXT,__gcc_except_tab
	.p2align	2, 0x0
GCC_except_table6:
Lexception0:
	.byte	255                             ; @LPStart Encoding = omit
	.byte	155                             ; @TType Encoding = indirect pcrel sdata4
	.uleb128 Lttbase0-Lttbaseref0
Lttbaseref0:
	.byte	1                               ; Call site Encoding = uleb128
	.uleb128 Lcst_end0-Lcst_begin0
Lcst_begin0:
	.uleb128 Lfunc_begin0-Lfunc_begin0      ; >> Call Site 1 <<
	.uleb128 Ltmp0-Lfunc_begin0             ;   Call between Lfunc_begin0 and Ltmp0
	.byte	0                               ;     has no landing pad
	.byte	0                               ;   On action: cleanup
	.uleb128 Ltmp0-Lfunc_begin0             ; >> Call Site 2 <<
	.uleb128 Ltmp5-Ltmp0                    ;   Call between Ltmp0 and Ltmp5
	.uleb128 Ltmp6-Lfunc_begin0             ;     jumps to Ltmp6
	.byte	5                               ;   On action: 3
	.uleb128 Ltmp7-Lfunc_begin0             ; >> Call Site 3 <<
	.uleb128 Ltmp10-Ltmp7                   ;   Call between Ltmp7 and Ltmp10
	.uleb128 Ltmp103-Lfunc_begin0           ;     jumps to Ltmp103
	.byte	5                               ;   On action: 3
	.uleb128 Ltmp10-Lfunc_begin0            ; >> Call Site 4 <<
	.uleb128 Ltmp11-Ltmp10                  ;   Call between Ltmp10 and Ltmp11
	.byte	0                               ;     has no landing pad
	.byte	0                               ;   On action: cleanup
	.uleb128 Ltmp11-Lfunc_begin0            ; >> Call Site 5 <<
	.uleb128 Ltmp12-Ltmp11                  ;   Call between Ltmp11 and Ltmp12
	.uleb128 Ltmp103-Lfunc_begin0           ;     jumps to Ltmp103
	.byte	5                               ;   On action: 3
	.uleb128 Ltmp13-Lfunc_begin0            ; >> Call Site 6 <<
	.uleb128 Ltmp26-Ltmp13                  ;   Call between Ltmp13 and Ltmp26
	.uleb128 Ltmp27-Lfunc_begin0            ;     jumps to Ltmp27
	.byte	5                               ;   On action: 3
	.uleb128 Ltmp28-Lfunc_begin0            ; >> Call Site 7 <<
	.uleb128 Ltmp31-Ltmp28                  ;   Call between Ltmp28 and Ltmp31
	.uleb128 Ltmp135-Lfunc_begin0           ;     jumps to Ltmp135
	.byte	0                               ;   On action: cleanup
	.uleb128 Ltmp31-Lfunc_begin0            ; >> Call Site 8 <<
	.uleb128 Ltmp32-Ltmp31                  ;   Call between Ltmp31 and Ltmp32
	.byte	0                               ;     has no landing pad
	.byte	0                               ;   On action: cleanup
	.uleb128 Ltmp32-Lfunc_begin0            ; >> Call Site 9 <<
	.uleb128 Ltmp33-Ltmp32                  ;   Call between Ltmp32 and Ltmp33
	.uleb128 Ltmp135-Lfunc_begin0           ;     jumps to Ltmp135
	.byte	0                               ;   On action: cleanup
	.uleb128 Ltmp34-Lfunc_begin0            ; >> Call Site 10 <<
	.uleb128 Ltmp35-Ltmp34                  ;   Call between Ltmp34 and Ltmp35
	.uleb128 Ltmp36-Lfunc_begin0            ;     jumps to Ltmp36
	.byte	5                               ;   On action: 3
	.uleb128 Ltmp37-Lfunc_begin0            ; >> Call Site 11 <<
	.uleb128 Ltmp38-Ltmp37                  ;   Call between Ltmp37 and Ltmp38
	.uleb128 Ltmp135-Lfunc_begin0           ;     jumps to Ltmp135
	.byte	0                               ;   On action: cleanup
	.uleb128 Ltmp39-Lfunc_begin0            ; >> Call Site 12 <<
	.uleb128 Ltmp42-Ltmp39                  ;   Call between Ltmp39 and Ltmp42
	.uleb128 Ltmp103-Lfunc_begin0           ;     jumps to Ltmp103
	.byte	5                               ;   On action: 3
	.uleb128 Ltmp43-Lfunc_begin0            ; >> Call Site 13 <<
	.uleb128 Ltmp44-Ltmp43                  ;   Call between Ltmp43 and Ltmp44
	.uleb128 Ltmp135-Lfunc_begin0           ;     jumps to Ltmp135
	.byte	0                               ;   On action: cleanup
	.uleb128 Ltmp45-Lfunc_begin0            ; >> Call Site 14 <<
	.uleb128 Ltmp50-Ltmp45                  ;   Call between Ltmp45 and Ltmp50
	.uleb128 Ltmp103-Lfunc_begin0           ;     jumps to Ltmp103
	.byte	5                               ;   On action: 3
	.uleb128 Ltmp51-Lfunc_begin0            ; >> Call Site 15 <<
	.uleb128 Ltmp52-Ltmp51                  ;   Call between Ltmp51 and Ltmp52
	.uleb128 Ltmp135-Lfunc_begin0           ;     jumps to Ltmp135
	.byte	0                               ;   On action: cleanup
	.uleb128 Ltmp53-Lfunc_begin0            ; >> Call Site 16 <<
	.uleb128 Ltmp62-Ltmp53                  ;   Call between Ltmp53 and Ltmp62
	.uleb128 Ltmp103-Lfunc_begin0           ;     jumps to Ltmp103
	.byte	5                               ;   On action: 3
	.uleb128 Ltmp63-Lfunc_begin0            ; >> Call Site 17 <<
	.uleb128 Ltmp64-Ltmp63                  ;   Call between Ltmp63 and Ltmp64
	.uleb128 Ltmp135-Lfunc_begin0           ;     jumps to Ltmp135
	.byte	0                               ;   On action: cleanup
	.uleb128 Ltmp65-Lfunc_begin0            ; >> Call Site 18 <<
	.uleb128 Ltmp68-Ltmp65                  ;   Call between Ltmp65 and Ltmp68
	.uleb128 Ltmp103-Lfunc_begin0           ;     jumps to Ltmp103
	.byte	5                               ;   On action: 3
	.uleb128 Ltmp69-Lfunc_begin0            ; >> Call Site 19 <<
	.uleb128 Ltmp70-Ltmp69                  ;   Call between Ltmp69 and Ltmp70
	.uleb128 Ltmp135-Lfunc_begin0           ;     jumps to Ltmp135
	.byte	0                               ;   On action: cleanup
	.uleb128 Ltmp71-Lfunc_begin0            ; >> Call Site 20 <<
	.uleb128 Ltmp72-Ltmp71                  ;   Call between Ltmp71 and Ltmp72
	.uleb128 Ltmp103-Lfunc_begin0           ;     jumps to Ltmp103
	.byte	5                               ;   On action: 3
	.uleb128 Ltmp73-Lfunc_begin0            ; >> Call Site 21 <<
	.uleb128 Ltmp74-Ltmp73                  ;   Call between Ltmp73 and Ltmp74
	.uleb128 Ltmp135-Lfunc_begin0           ;     jumps to Ltmp135
	.byte	0                               ;   On action: cleanup
	.uleb128 Ltmp75-Lfunc_begin0            ; >> Call Site 22 <<
	.uleb128 Ltmp78-Ltmp75                  ;   Call between Ltmp75 and Ltmp78
	.uleb128 Ltmp103-Lfunc_begin0           ;     jumps to Ltmp103
	.byte	5                               ;   On action: 3
	.uleb128 Ltmp79-Lfunc_begin0            ; >> Call Site 23 <<
	.uleb128 Ltmp80-Ltmp79                  ;   Call between Ltmp79 and Ltmp80
	.uleb128 Ltmp135-Lfunc_begin0           ;     jumps to Ltmp135
	.byte	0                               ;   On action: cleanup
	.uleb128 Ltmp81-Lfunc_begin0            ; >> Call Site 24 <<
	.uleb128 Ltmp82-Ltmp81                  ;   Call between Ltmp81 and Ltmp82
	.uleb128 Ltmp103-Lfunc_begin0           ;     jumps to Ltmp103
	.byte	5                               ;   On action: 3
	.uleb128 Ltmp83-Lfunc_begin0            ; >> Call Site 25 <<
	.uleb128 Ltmp84-Ltmp83                  ;   Call between Ltmp83 and Ltmp84
	.uleb128 Ltmp135-Lfunc_begin0           ;     jumps to Ltmp135
	.byte	0                               ;   On action: cleanup
	.uleb128 Ltmp85-Lfunc_begin0            ; >> Call Site 26 <<
	.uleb128 Ltmp88-Ltmp85                  ;   Call between Ltmp85 and Ltmp88
	.uleb128 Ltmp103-Lfunc_begin0           ;     jumps to Ltmp103
	.byte	5                               ;   On action: 3
	.uleb128 Ltmp89-Lfunc_begin0            ; >> Call Site 27 <<
	.uleb128 Ltmp90-Ltmp89                  ;   Call between Ltmp89 and Ltmp90
	.uleb128 Ltmp135-Lfunc_begin0           ;     jumps to Ltmp135
	.byte	0                               ;   On action: cleanup
	.uleb128 Ltmp91-Lfunc_begin0            ; >> Call Site 28 <<
	.uleb128 Ltmp96-Ltmp91                  ;   Call between Ltmp91 and Ltmp96
	.uleb128 Ltmp103-Lfunc_begin0           ;     jumps to Ltmp103
	.byte	5                               ;   On action: 3
	.uleb128 Ltmp97-Lfunc_begin0            ; >> Call Site 29 <<
	.uleb128 Ltmp98-Ltmp97                  ;   Call between Ltmp97 and Ltmp98
	.uleb128 Ltmp135-Lfunc_begin0           ;     jumps to Ltmp135
	.byte	0                               ;   On action: cleanup
	.uleb128 Ltmp99-Lfunc_begin0            ; >> Call Site 30 <<
	.uleb128 Ltmp102-Ltmp99                 ;   Call between Ltmp99 and Ltmp102
	.uleb128 Ltmp103-Lfunc_begin0           ;     jumps to Ltmp103
	.byte	5                               ;   On action: 3
	.uleb128 Ltmp104-Lfunc_begin0           ; >> Call Site 31 <<
	.uleb128 Ltmp107-Ltmp104                ;   Call between Ltmp104 and Ltmp107
	.uleb128 Ltmp135-Lfunc_begin0           ;     jumps to Ltmp135
	.byte	0                               ;   On action: cleanup
	.uleb128 Ltmp108-Lfunc_begin0           ; >> Call Site 32 <<
	.uleb128 Ltmp109-Ltmp108                ;   Call between Ltmp108 and Ltmp109
	.uleb128 Ltmp125-Lfunc_begin0           ;     jumps to Ltmp125
	.byte	5                               ;   On action: 3
	.uleb128 Ltmp110-Lfunc_begin0           ; >> Call Site 33 <<
	.uleb128 Ltmp113-Ltmp110                ;   Call between Ltmp110 and Ltmp113
	.uleb128 Ltmp114-Lfunc_begin0           ;     jumps to Ltmp114
	.byte	5                               ;   On action: 3
	.uleb128 Ltmp115-Lfunc_begin0           ; >> Call Site 34 <<
	.uleb128 Ltmp118-Ltmp115                ;   Call between Ltmp115 and Ltmp118
	.uleb128 Ltmp135-Lfunc_begin0           ;     jumps to Ltmp135
	.byte	0                               ;   On action: cleanup
	.uleb128 Ltmp119-Lfunc_begin0           ; >> Call Site 35 <<
	.uleb128 Ltmp124-Ltmp119                ;   Call between Ltmp119 and Ltmp124
	.uleb128 Ltmp125-Lfunc_begin0           ;     jumps to Ltmp125
	.byte	5                               ;   On action: 3
	.uleb128 Ltmp133-Lfunc_begin0           ; >> Call Site 36 <<
	.uleb128 Ltmp134-Ltmp133                ;   Call between Ltmp133 and Ltmp134
	.uleb128 Ltmp135-Lfunc_begin0           ;     jumps to Ltmp135
	.byte	0                               ;   On action: cleanup
	.uleb128 Ltmp134-Lfunc_begin0           ; >> Call Site 37 <<
	.uleb128 Ltmp126-Ltmp134                ;   Call between Ltmp134 and Ltmp126
	.byte	0                               ;     has no landing pad
	.byte	0                               ;   On action: cleanup
	.uleb128 Ltmp126-Lfunc_begin0           ; >> Call Site 38 <<
	.uleb128 Ltmp127-Ltmp126                ;   Call between Ltmp126 and Ltmp127
	.uleb128 Ltmp135-Lfunc_begin0           ;     jumps to Ltmp135
	.byte	0                               ;   On action: cleanup
	.uleb128 Ltmp127-Lfunc_begin0           ; >> Call Site 39 <<
	.uleb128 Ltmp128-Ltmp127                ;   Call between Ltmp127 and Ltmp128
	.byte	0                               ;     has no landing pad
	.byte	0                               ;   On action: cleanup
	.uleb128 Ltmp128-Lfunc_begin0           ; >> Call Site 40 <<
	.uleb128 Ltmp129-Ltmp128                ;   Call between Ltmp128 and Ltmp129
	.uleb128 Ltmp130-Lfunc_begin0           ;     jumps to Ltmp130
	.byte	0                               ;   On action: cleanup
	.uleb128 Ltmp131-Lfunc_begin0           ; >> Call Site 41 <<
	.uleb128 Ltmp132-Ltmp131                ;   Call between Ltmp131 and Ltmp132
	.uleb128 Ltmp135-Lfunc_begin0           ;     jumps to Ltmp135
	.byte	0                               ;   On action: cleanup
	.uleb128 Ltmp132-Lfunc_begin0           ; >> Call Site 42 <<
	.uleb128 Lfunc_end0-Ltmp132             ;   Call between Ltmp132 and Lfunc_end0
	.byte	0                               ;     has no landing pad
	.byte	0                               ;   On action: cleanup
Lcst_end0:
	.byte	0                               ; >> Action Record 1 <<
                                        ;   Cleanup
	.byte	0                               ;   No further actions
	.byte	0                               ; >> Action Record 2 <<
                                        ;   Cleanup
	.byte	125                             ;   Continue to action 1
	.byte	1                               ; >> Action Record 3 <<
                                        ;   Catch TypeInfo 1
	.byte	125                             ;   Continue to action 2
	.p2align	2, 0x0
                                        ; >> Catch TypeInfos <<
Ltmp139:                                ; TypeInfo 1
	.long	_OBJC_EHTYPE_id@GOT-Ltmp139
Lttbase0:
	.p2align	2, 0x0
                                        ; -- End function
	.section	__TEXT,__text,regular,pure_instructions
	.p2align	2                               ; -- Begin function fname
_fname:                                 ; @fname
	.cfi_startproc
; %bb.0:
	pacibsp
	sub	sp, sp, #80
	stp	x20, x19, [sp, #48]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #64]             ; 16-byte Folded Spill
	add	x29, sp, #64
	.cfi_def_cfa w29, 16
	.cfi_offset w30, -8
	.cfi_offset w29, -16
	.cfi_offset w19, -24
	.cfi_offset w20, -32
Lloh184:
	adrp	x8, ___stack_chk_guard@GOTPAGE
Lloh185:
	ldr	x8, [x8, ___stack_chk_guard@GOTPAGEOFF]
Lloh186:
	ldr	x8, [x8]
	stur	x8, [x29, #-24]
Lloh187:
	adrp	x19, l__unnamed_cfstring_.39@PAGE
Lloh188:
	add	x19, x19, l__unnamed_cfstring_.39@PAGEOFF
	cbz	x0, LBB7_5
; %bb.1:
Lloh189:
	adrp	x8, _gGnames@PAGE
Lloh190:
	ldr	x8, [x8, _gGnames@PAGEOFF]
	cbz	x8, LBB7_5
; %bb.2:
	mov	x20, x0
	lsr	x9, x0, #14
	add	x0, x8, x9, lsl #3
	str	xzr, [sp]
	mov	x1, sp
	mov	w2, #8                          ; =0x8
	bl	_fc_kread
	ldr	x8, [sp]
	cbz	x8, LBB7_5
; %bb.3:
	ubfiz	x9, x20, #3, #14
	str	xzr, [sp]
	add	x0, x8, x9
	mov	x1, sp
	mov	w2, #8                          ; =0x8
	bl	_fc_kread
	ldr	x8, [sp]
	cbz	x8, LBB7_5
; %bb.4:
	strb	wzr, [sp, #32]
	movi.2d	v0, #0000000000000000
	stp	q0, q0, [sp]
	add	x0, x8, #16
	mov	x1, sp
	mov	w2, #32                         ; =0x20
	bl	_fc_kread
Lloh191:
	adrp	x8, _OBJC_CLASSLIST_REFERENCES_$_@PAGE
Lloh192:
	ldr	x0, [x8, _OBJC_CLASSLIST_REFERENCES_$_@PAGEOFF]
Lloh193:
	adrp	x8, _OBJC_SELECTOR_REFERENCES_.41@PAGE
Lloh194:
	ldr	x1, [x8, _OBJC_SELECTOR_REFERENCES_.41@PAGEOFF]
	mov	x2, sp
	bl	_objc_msgSend
	mov	x29, x29
	bl	_objc_retainAutoreleasedReturnValue
	mov	x20, x0
	cmp	x0, #0
	csel	x0, x19, x0, eq
	bl	_objc_retain
	mov	x19, x0
	mov	x0, x20
	bl	_objc_release
LBB7_5:
	ldur	x8, [x29, #-24]
Lloh195:
	adrp	x9, ___stack_chk_guard@GOTPAGE
Lloh196:
	ldr	x9, [x9, ___stack_chk_guard@GOTPAGEOFF]
Lloh197:
	ldr	x9, [x9]
	cmp	x9, x8
	b.ne	LBB7_7
; %bb.6:
	mov	x0, x19
	ldp	x29, x30, [sp, #64]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #48]             ; 16-byte Folded Reload
	add	sp, sp, #80
	autibsp
	eor	x16, x30, x30, lsl #1
	tbz	x16, #62, Ltmp140
	brk	#0xc471
Ltmp140:
	b	_objc_autoreleaseReturnValue
LBB7_7:
	bl	___stack_chk_fail
	.loh AdrpAdd	Lloh187, Lloh188
	.loh AdrpLdrGotLdr	Lloh184, Lloh185, Lloh186
	.loh AdrpLdr	Lloh189, Lloh190
	.loh AdrpLdr	Lloh193, Lloh194
	.loh AdrpAdrp	Lloh191, Lloh193
	.loh AdrpLdr	Lloh191, Lloh192
	.loh AdrpLdrGotLdr	Lloh195, Lloh196, Lloh197
	.cfi_endproc
                                        ; -- End function
	.section	__TEXT,__cstring,cstring_literals
l_.str:                                 ; @.str
	.asciz	"v8@?0"

	.private_extern	"___block_descriptor_32_e5_v8?0l" ; @"__block_descriptor_32_e5_v8\01?0l"
	.section	__DATA,__const
	.globl	"___block_descriptor_32_e5_v8?0l"
	.weak_def_can_be_hidden	"___block_descriptor_32_e5_v8?0l"
	.p2align	3, 0x0
"___block_descriptor_32_e5_v8?0l":
	.quad	0                               ; 0x0
	.quad	32                              ; 0x20
	.quad	l_.str
	.quad	0

	.p2align	3, 0x0                          ; @__block_literal_global
___block_literal_global:
	.quad	__NSConcreteGlobalBlock@AUTH(da,27361,addr)
	.long	1342177280                      ; 0x50000000
	.long	0                               ; 0x0
	.quad	___vkesp_ctor_block_invoke@AUTH(ia,0,addr)
	.quad	"___block_descriptor_32_e5_v8?0l"

	.section	__TEXT,__cstring,cstring_literals
l_.str.1:                               ; @.str.1
	.asciz	"[ov] VkEsp ctor start"

	.section	__DATA,__cfstring
	.p2align	3, 0x0                          ; @_unnamed_cfstring_
l__unnamed_cfstring_:
	.quad	___CFConstantStringClassReference@AUTH(da,27361,addr)
	.long	1992                            ; 0x7c8
	.space	4
	.quad	l_.str.1
	.quad	21                              ; 0x15

.zerofill __DATA,__bss,_gWin,8,3        ; @gWin
.zerofill __DATA,__bss,_gLayer,8,3      ; @gLayer
	.section	__DATA,__const
	.p2align	3, 0x0                          ; @__block_literal_global.3
___block_literal_global.3:
	.quad	__NSConcreteGlobalBlock@AUTH(da,27361,addr)
	.long	1342177280                      ; 0x50000000
	.long	0                               ; 0x0
	.quad	___vkesp_retry_block_invoke@AUTH(ia,0,addr)
	.quad	"___block_descriptor_32_e5_v8?0l"

.zerofill __DATA,__bss,_gStarted,1,2    ; @gStarted
.zerofill __DATA,__bss,_gRun,4,2        ; @gRun
.zerofill __DATA,__bss,_gThread,8,3     ; @gThread
	.section	__TEXT,__cstring,cstring_literals
l_.str.5:                               ; @.str.5
	.asciz	"[ov] pthread_create failed"

	.section	__DATA,__cfstring
	.p2align	3, 0x0                          ; @_unnamed_cfstring_.6
l__unnamed_cfstring_.6:
	.quad	___CFConstantStringClassReference@AUTH(da,27361,addr)
	.long	1992                            ; 0x7c8
	.space	4
	.quad	l_.str.5
	.quad	26                              ; 0x1a

	.section	__TEXT,__cstring,cstring_literals
l_.str.8:                               ; @.str.8
	.asciz	"[ov] kernel_run returned %d"

	.section	__DATA,__cfstring
	.p2align	3, 0x0                          ; @_unnamed_cfstring_.9
l__unnamed_cfstring_.9:
	.quad	___CFConstantStringClassReference@AUTH(da,27361,addr)
	.long	1992                            ; 0x7c8
	.space	4
	.quad	l_.str.8
	.quad	27                              ; 0x1b

	.section	__DATA,__const
	.p2align	3, 0x0                          ; @__block_literal_global.11
___block_literal_global.11:
	.quad	__NSConcreteGlobalBlock@AUTH(da,27361,addr)
	.long	1342177280                      ; 0x50000000
	.long	0                               ; 0x0
	.quad	___vkesp_session_block_invoke@AUTH(ia,0,addr)
	.quad	"___block_descriptor_32_e5_v8?0l"

.zerofill __DATA,__bss,_gBase,8,3       ; @gBase
	.section	__TEXT,__cstring,cstring_literals
l_.str.13:                              ; @.str.13
	.asciz	"[ov] gBase=0x%llx (proc=0x%llx map=0x%llx)"

	.section	__DATA,__cfstring
	.p2align	3, 0x0                          ; @_unnamed_cfstring_.14
l__unnamed_cfstring_.14:
	.quad	___CFConstantStringClassReference@AUTH(da,27361,addr)
	.long	1992                            ; 0x7c8
	.space	4
	.quad	l_.str.13
	.quad	42                              ; 0x2a

.zerofill __DATA,__bss,_gBoxCount,4,2   ; @gBoxCount
.zerofill __DATA,__bss,_gCharN,4,2      ; @gCharN
.zerofill __DATA,__bss,_gGnames,8,3     ; @gGnames
.zerofill __DATA,__bss,_gTick,4,2       ; @gTick
	.section	__TEXT,__cstring,cstring_literals
l_.str.16:                              ; @.str.16
	.asciz	"[ov] GWorld=0 (gBase=0x%llx)"

	.section	__DATA,__cfstring
	.p2align	3, 0x0                          ; @_unnamed_cfstring_.17
l__unnamed_cfstring_.17:
	.quad	___CFConstantStringClassReference@AUTH(da,27361,addr)
	.long	1992                            ; 0x7c8
	.space	4
	.quad	l_.str.16
	.quad	28                              ; 0x1c

	.section	__TEXT,__cstring,cstring_literals
l_.str.19:                              ; @.str.19
	.asciz	"[ov] level 0"

	.section	__DATA,__cfstring
	.p2align	3, 0x0                          ; @_unnamed_cfstring_.20
l__unnamed_cfstring_.20:
	.quad	___CFConstantStringClassReference@AUTH(da,27361,addr)
	.long	1992                            ; 0x7c8
	.space	4
	.quad	l_.str.19
	.quad	12                              ; 0xc

	.section	__TEXT,__cstring,cstring_literals
l_.str.22:                              ; @.str.22
	.asciz	"[ov] actors bad %u"

	.section	__DATA,__cfstring
	.p2align	3, 0x0                          ; @_unnamed_cfstring_.23
l__unnamed_cfstring_.23:
	.quad	___CFConstantStringClassReference@AUTH(da,27361,addr)
	.long	1992                            ; 0x7c8
	.space	4
	.quad	l_.str.22
	.quad	18                              ; 0x12

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_:                  ; @OBJC_METH_VAR_NAME_
	.asciz	"lowercaseString"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_
_OBJC_SELECTOR_REFERENCES_:
	.quad	l_OBJC_METH_VAR_NAME_

	.section	__TEXT,__cstring,cstring_literals
l_.str.25:                              ; @.str.25
	.asciz	"playercameramanager"

	.section	__DATA,__cfstring
	.p2align	3, 0x0                          ; @_unnamed_cfstring_.26
l__unnamed_cfstring_.26:
	.quad	___CFConstantStringClassReference@AUTH(da,27361,addr)
	.long	1992                            ; 0x7c8
	.space	4
	.quad	l_.str.25
	.quad	19                              ; 0x13

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.27:               ; @OBJC_METH_VAR_NAME_.27
	.asciz	"containsString:"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.28
_OBJC_SELECTOR_REFERENCES_.28:
	.quad	l_OBJC_METH_VAR_NAME_.27

	.section	__TEXT,__cstring,cstring_literals
l_.str.30:                              ; @.str.30
	.asciz	"[ov] cam not found"

	.section	__DATA,__cfstring
	.p2align	3, 0x0                          ; @_unnamed_cfstring_.31
l__unnamed_cfstring_.31:
	.quad	___CFConstantStringClassReference@AUTH(da,27361,addr)
	.long	1992                            ; 0x7c8
	.space	4
	.quad	l_.str.30
	.quad	18                              ; 0x12

	.section	__DATA,__data
	.p2align	3, 0x0                          ; @gScreenW
_gScreenW:
	.quad	0x4079200000000000              ; double 402

	.p2align	3, 0x0                          ; @gScreenH
_gScreenH:
	.quad	0x408b500000000000              ; double 874

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.32:               ; @OBJC_METH_VAR_NAME_.32
	.asciz	"length"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.33
_OBJC_SELECTOR_REFERENCES_.33:
	.quad	l_OBJC_METH_VAR_NAME_.32

.zerofill __DATA,__bss,_gBoxes,16384,3  ; @gBoxes
	.section	__TEXT,__cstring,cstring_literals
l_.str.35:                              ; @.str.35
	.asciz	"[ov] char=%d box=%d fov=%.1f"

	.section	__DATA,__cfstring
	.p2align	3, 0x0                          ; @_unnamed_cfstring_.36
l__unnamed_cfstring_.36:
	.quad	___CFConstantStringClassReference@AUTH(da,27361,addr)
	.long	1992                            ; 0x7c8
	.space	4
	.quad	l_.str.35
	.quad	28                              ; 0x1c

	.section	__TEXT,__cstring,cstring_literals
l_.str.38:                              ; @.str.38
	.space	1

	.section	__DATA,__cfstring
	.p2align	3, 0x0                          ; @_unnamed_cfstring_.39
l__unnamed_cfstring_.39:
	.quad	___CFConstantStringClassReference@AUTH(da,27361,addr)
	.long	1992                            ; 0x7c8
	.space	4
	.quad	l_.str.38
	.quad	0                               ; 0x0

	.section	__DATA,__rl_clsrefs,regular,no_dead_strip
	.p2align	3, 0x0                          ; @"OBJC_CLASSLIST_REFERENCES_$_"
_OBJC_CLASSLIST_REFERENCES_$_:
	.quad	_OBJC_CLASS_$_NSString

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.40:               ; @OBJC_METH_VAR_NAME_.40
	.asciz	"stringWithUTF8String:"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.41
_OBJC_SELECTOR_REFERENCES_.41:
	.quad	l_OBJC_METH_VAR_NAME_.40

	.section	__TEXT,__cstring,cstring_literals
l_.str.43:                              ; @.str.43
	.asciz	"stextra"

	.section	__DATA,__cfstring
	.p2align	3, 0x0                          ; @_unnamed_cfstring_.44
l__unnamed_cfstring_.44:
	.quad	___CFConstantStringClassReference@AUTH(da,27361,addr)
	.long	1992                            ; 0x7c8
	.space	4
	.quad	l_.str.43
	.quad	7                               ; 0x7

	.section	__TEXT,__cstring,cstring_literals
l_.str.46:                              ; @.str.46
	.asciz	"char"

	.section	__DATA,__cfstring
	.p2align	3, 0x0                          ; @_unnamed_cfstring_.47
l__unnamed_cfstring_.47:
	.quad	___CFConstantStringClassReference@AUTH(da,27361,addr)
	.long	1992                            ; 0x7c8
	.space	4
	.quad	l_.str.46
	.quad	4                               ; 0x4

	.section	__TEXT,__cstring,cstring_literals
l_.str.49:                              ; @.str.49
	.asciz	"simplechar"

	.section	__DATA,__cfstring
	.p2align	3, 0x0                          ; @_unnamed_cfstring_.50
l__unnamed_cfstring_.50:
	.quad	___CFConstantStringClassReference@AUTH(da,27361,addr)
	.long	1992                            ; 0x7c8
	.space	4
	.quad	l_.str.49
	.quad	10                              ; 0xa

	.section	__TEXT,__cstring,cstring_literals
l_.str.52:                              ; @.str.52
	.asciz	"trainplayerpawn"

	.section	__DATA,__cfstring
	.p2align	3, 0x0                          ; @_unnamed_cfstring_.53
l__unnamed_cfstring_.53:
	.quad	___CFConstantStringClassReference@AUTH(da,27361,addr)
	.long	1992                            ; 0x7c8
	.space	4
	.quad	l_.str.52
	.quad	15                              ; 0xf

	.section	__TEXT,__cstring,cstring_literals
l_.str.55:                              ; @.str.55
	.asciz	"chara"

	.section	__DATA,__cfstring
	.p2align	3, 0x0                          ; @_unnamed_cfstring_.56
l__unnamed_cfstring_.56:
	.quad	___CFConstantStringClassReference@AUTH(da,27361,addr)
	.long	1992                            ; 0x7c8
	.space	4
	.quad	l_.str.55
	.quad	5                               ; 0x5

	.section	__DATA,__rl_clsrefs,regular,no_dead_strip
	.p2align	3, 0x0                          ; @"OBJC_CLASSLIST_REFERENCES_$_.57"
_OBJC_CLASSLIST_REFERENCES_$_.57:
	.quad	_OBJC_CLASS_$_UIScreen

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.58:               ; @OBJC_METH_VAR_NAME_.58
	.asciz	"mainScreen"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.59
_OBJC_SELECTOR_REFERENCES_.59:
	.quad	l_OBJC_METH_VAR_NAME_.58

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.60:               ; @OBJC_METH_VAR_NAME_.60
	.asciz	"bounds"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.61
_OBJC_SELECTOR_REFERENCES_.61:
	.quad	l_OBJC_METH_VAR_NAME_.60

	.section	__DATA,__rl_clsrefs,regular,no_dead_strip
	.p2align	3, 0x0                          ; @"OBJC_CLASSLIST_REFERENCES_$_.62"
_OBJC_CLASSLIST_REFERENCES_$_.62:
	.quad	_OBJC_CLASS_$_UIWindow

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.63:               ; @OBJC_METH_VAR_NAME_.63
	.asciz	"initWithWindowScene:"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.64
_OBJC_SELECTOR_REFERENCES_.64:
	.quad	l_OBJC_METH_VAR_NAME_.63

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.65:               ; @OBJC_METH_VAR_NAME_.65
	.asciz	"initWithFrame:"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.66
_OBJC_SELECTOR_REFERENCES_.66:
	.quad	l_OBJC_METH_VAR_NAME_.65

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.67:               ; @OBJC_METH_VAR_NAME_.67
	.asciz	"setFrame:"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.68
_OBJC_SELECTOR_REFERENCES_.68:
	.quad	l_OBJC_METH_VAR_NAME_.67

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.69:               ; @OBJC_METH_VAR_NAME_.69
	.asciz	"setWindowLevel:"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.70
_OBJC_SELECTOR_REFERENCES_.70:
	.quad	l_OBJC_METH_VAR_NAME_.69

	.section	__DATA,__rl_clsrefs,regular,no_dead_strip
	.p2align	3, 0x0                          ; @"OBJC_CLASSLIST_REFERENCES_$_.71"
_OBJC_CLASSLIST_REFERENCES_$_.71:
	.quad	_OBJC_CLASS_$_UIColor

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.72:               ; @OBJC_METH_VAR_NAME_.72
	.asciz	"clearColor"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.73
_OBJC_SELECTOR_REFERENCES_.73:
	.quad	l_OBJC_METH_VAR_NAME_.72

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.74:               ; @OBJC_METH_VAR_NAME_.74
	.asciz	"setBackgroundColor:"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.75
_OBJC_SELECTOR_REFERENCES_.75:
	.quad	l_OBJC_METH_VAR_NAME_.74

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.76:               ; @OBJC_METH_VAR_NAME_.76
	.asciz	"setUserInteractionEnabled:"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.77
_OBJC_SELECTOR_REFERENCES_.77:
	.quad	l_OBJC_METH_VAR_NAME_.76

	.section	__DATA,__rl_clsrefs,regular,no_dead_strip
	.p2align	3, 0x0                          ; @"OBJC_CLASSLIST_REFERENCES_$_.78"
_OBJC_CLASSLIST_REFERENCES_$_.78:
	.quad	_OBJC_CLASS_$_CAShapeLayer

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.79:               ; @OBJC_METH_VAR_NAME_.79
	.asciz	"layer"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.80
_OBJC_SELECTOR_REFERENCES_.80:
	.quad	l_OBJC_METH_VAR_NAME_.79

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.81:               ; @OBJC_METH_VAR_NAME_.81
	.asciz	"CGColor"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.82
_OBJC_SELECTOR_REFERENCES_.82:
	.quad	l_OBJC_METH_VAR_NAME_.81

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.83:               ; @OBJC_METH_VAR_NAME_.83
	.asciz	"setFillColor:"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.84
_OBJC_SELECTOR_REFERENCES_.84:
	.quad	l_OBJC_METH_VAR_NAME_.83

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.85:               ; @OBJC_METH_VAR_NAME_.85
	.asciz	"greenColor"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.86
_OBJC_SELECTOR_REFERENCES_.86:
	.quad	l_OBJC_METH_VAR_NAME_.85

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.87:               ; @OBJC_METH_VAR_NAME_.87
	.asciz	"setStrokeColor:"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.88
_OBJC_SELECTOR_REFERENCES_.88:
	.quad	l_OBJC_METH_VAR_NAME_.87

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.89:               ; @OBJC_METH_VAR_NAME_.89
	.asciz	"setLineWidth:"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.90
_OBJC_SELECTOR_REFERENCES_.90:
	.quad	l_OBJC_METH_VAR_NAME_.89

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.91:               ; @OBJC_METH_VAR_NAME_.91
	.asciz	"addSublayer:"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.92
_OBJC_SELECTOR_REFERENCES_.92:
	.quad	l_OBJC_METH_VAR_NAME_.91

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.93:               ; @OBJC_METH_VAR_NAME_.93
	.asciz	"setHidden:"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.94
_OBJC_SELECTOR_REFERENCES_.94:
	.quad	l_OBJC_METH_VAR_NAME_.93

	.section	__TEXT,__cstring,cstring_literals
l_.str.96:                              ; @.str.96
	.asciz	"[ov] window ready (scene=%d, %.0fx%.0f)"

	.section	__DATA,__cfstring
	.p2align	3, 0x0                          ; @_unnamed_cfstring_.97
l__unnamed_cfstring_.97:
	.quad	___CFConstantStringClassReference@AUTH(da,27361,addr)
	.long	1992                            ; 0x7c8
	.space	4
	.quad	l_.str.96
	.quad	39                              ; 0x27

	.section	__DATA,__rl_clsrefs,regular,no_dead_strip
	.p2align	3, 0x0                          ; @"OBJC_CLASSLIST_REFERENCES_$_.98"
_OBJC_CLASSLIST_REFERENCES_$_.98:
	.quad	_OBJC_CLASS_$_UIBezierPath

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.99:               ; @OBJC_METH_VAR_NAME_.99
	.asciz	"bezierPath"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.100
_OBJC_SELECTOR_REFERENCES_.100:
	.quad	l_OBJC_METH_VAR_NAME_.99

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.101:              ; @OBJC_METH_VAR_NAME_.101
	.asciz	"bezierPathWithRect:"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.102
_OBJC_SELECTOR_REFERENCES_.102:
	.quad	l_OBJC_METH_VAR_NAME_.101

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.103:              ; @OBJC_METH_VAR_NAME_.103
	.asciz	"appendPath:"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.104
_OBJC_SELECTOR_REFERENCES_.104:
	.quad	l_OBJC_METH_VAR_NAME_.103

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.105:              ; @OBJC_METH_VAR_NAME_.105
	.asciz	"CGPath"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.106
_OBJC_SELECTOR_REFERENCES_.106:
	.quad	l_OBJC_METH_VAR_NAME_.105

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.107:              ; @OBJC_METH_VAR_NAME_.107
	.asciz	"setPath:"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.108
_OBJC_SELECTOR_REFERENCES_.108:
	.quad	l_OBJC_METH_VAR_NAME_.107

	.section	__TEXT,__cstring,cstring_literals
l_.str.110:                             ; @.str.110
	.asciz	"[ov] draw exception: %@"

	.section	__DATA,__cfstring
	.p2align	3, 0x0                          ; @_unnamed_cfstring_.111
l__unnamed_cfstring_.111:
	.quad	___CFConstantStringClassReference@AUTH(da,27361,addr)
	.long	1992                            ; 0x7c8
	.space	4
	.quad	l_.str.110
	.quad	23                              ; 0x17

	.section	__DATA,__rl_clsrefs,regular,no_dead_strip
	.p2align	3, 0x0                          ; @"OBJC_CLASSLIST_REFERENCES_$_.112"
_OBJC_CLASSLIST_REFERENCES_$_.112:
	.quad	_OBJC_CLASS_$_UIApplication

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.113:              ; @OBJC_METH_VAR_NAME_.113
	.asciz	"sharedApplication"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.114
_OBJC_SELECTOR_REFERENCES_.114:
	.quad	l_OBJC_METH_VAR_NAME_.113

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.115:              ; @OBJC_METH_VAR_NAME_.115
	.asciz	"connectedScenes"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.116
_OBJC_SELECTOR_REFERENCES_.116:
	.quad	l_OBJC_METH_VAR_NAME_.115

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.117:              ; @OBJC_METH_VAR_NAME_.117
	.asciz	"countByEnumeratingWithState:objects:count:"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.118
_OBJC_SELECTOR_REFERENCES_.118:
	.quad	l_OBJC_METH_VAR_NAME_.117

	.section	__DATA,__rl_clsrefs,regular,no_dead_strip
	.p2align	3, 0x0                          ; @"OBJC_CLASSLIST_REFERENCES_$_.119"
_OBJC_CLASSLIST_REFERENCES_$_.119:
	.quad	_OBJC_CLASS_$_UIWindowScene

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.120:              ; @OBJC_METH_VAR_NAME_.120
	.asciz	"activationState"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.121
_OBJC_SELECTOR_REFERENCES_.121:
	.quad	l_OBJC_METH_VAR_NAME_.120

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.122:              ; @OBJC_METH_VAR_NAME_.122
	.asciz	"session"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.123
_OBJC_SELECTOR_REFERENCES_.123:
	.quad	l_OBJC_METH_VAR_NAME_.122

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.124:              ; @OBJC_METH_VAR_NAME_.124
	.asciz	"role"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.125
_OBJC_SELECTOR_REFERENCES_.125:
	.quad	l_OBJC_METH_VAR_NAME_.124

	.section	__TEXT,__objc_methname,cstring_literals
l_OBJC_METH_VAR_NAME_.126:              ; @OBJC_METH_VAR_NAME_.126
	.asciz	"isEqualToString:"

	.section	__DATA,__objc_selrefs,literal_pointers,no_dead_strip
	.p2align	3, 0x0                          ; @OBJC_SELECTOR_REFERENCES_.127
_OBJC_SELECTOR_REFERENCES_.127:
	.quad	l_OBJC_METH_VAR_NAME_.126

	.section	__DATA,__rl_ctors,regular,no_dead_strip
	.p2align	3, 0x0
	.quad	l_rl_tweak_name
	.quad	_vkesp_ctor
	.linker_option "-framework", "UIKit"
	.linker_option "-framework", "FileProvider"
	.linker_option "-framework", "UserNotifications"
	.linker_option "-framework", "Symbols"
	.linker_option "-framework", "CoreText"
	.linker_option "-framework", "CoreImage"
	.linker_option "-framework", "ImageIO"
	.linker_option "-framework", "QuartzCore"
	.linker_option "-framework", "CoreVideo"
	.linker_option "-framework", "OpenGLES"
	.linker_option "-framework", "Metal"
	.linker_option "-framework", "IOSurface"
	.linker_option "-framework", "Foundation"
	.linker_option "-framework", "CFNetwork"
	.linker_option "-framework", "Security"
	.linker_option "-framework", "CoreGraphics"
	.linker_option "-framework", "CoreFoundation"
	.linker_option "-framework", "UIUtilities"
	.section	__DATA,__objc_imageinfo,regular,no_dead_strip
L_OBJC_IMAGE_INFO:
	.long	0
	.long	80

	.section	__DATA,__auth_ptr
	.p2align	3, 0x0
l___chkstk_darwin$auth_ptr$ia$0$addr:
	.quad	___chkstk_darwin@AUTH(ia,0,addr)

	.section	__TEXT,__cstring,cstring_literals
l_rl_tweak_name:
	.asciz	"VkEsp"
.subsections_via_symbols
