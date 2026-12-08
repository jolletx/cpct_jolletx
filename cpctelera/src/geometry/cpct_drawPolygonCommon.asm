;;-----------------------------LICENSE NOTICE------------------------------------
;;  This file is part of CPCtelera: An Amstrad CPC Game Engine
;;  Copyright (C) 2026 Xavier Jollet (@SagaDS)
;;  Copyright (C) 2026 ronaldo / Fremos / Cheesetea / ByteRealms (@FranGallegoBR)
;;
;;  This program is free software: you can redistribute it and/or modify
;;  it under the terms of the GNU Lesser General Public License as published by
;;  the Free Software Foundation, either version 3 of the License, or
;;  (at your option) any later version.
;;
;;  This program is distributed in the hope that it will be useful,
;;  but WITHOUT ANY WARRANTY; without even the implied warranty of
;;  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;;  GNU Lesser General Public License for more details.
;;
;;  You should have received a copy of the GNU Lesser General Public License
;;  along with this program.  If not, see <http://www.gnu.org/licenses/>.
;;-------------------------------------------------------------------------------

;; Common implementation for cpct_drawPolygonM0/M1 variants.
;; Define macro CallLineMethod to select compact or fast line routine
;; before including this file.

.globl geomStartScreen
.globl geomInputPtr
.globl geomInputColor
.globl geomStep
.globl geomX0
.globl geomY0

.area _CODE

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; Function: cpct_drawPolygonXXX
;;
;;    Draw a polygon defined by a list of vertex on screen.
;;    
;;
;; C Definition:
;;    void <cpct_drawPolygonXXX>(u16 vmen, u16 *PtArray, u8 NbPoints, u8 pen);
;;
;; Input Parameters:
;;    (2B HL)     vmem     - Video memory  (Typicaly 0xC000)
;;    (2B DE)     PtArray  - Adress of point array stored as (u16 x, u16 y)
;;    (1B  C)     NbPoints - Size of PtArray in points
;;    (1B  B)     pen      - Color pen to use
;;
;; Details:
;;    Draw a polygon of points defined by a list of points.
;;    Automaticaly draws the closing edge between first and last point.
;;    All points must be inside screen coordinates as cpct_drawLineXXX is used. 
;;    All version exists with same definition:
;;      - cpct_drawPolygonM1   uses cpct_drawLineM1
;;      - cpct_drawPolygonM0   uses cpct_drawLineM0
;;      - cpct_drawPolygonM1_f uses cpct_drawLineM1_f
;;      - cpct_drawPolygonM0_f uses cpct_drawLineM0_f
;; 
;; Destroyed Register values:
;;    AF, BC, DE, HL
;;
;; Required memory:
;;    83 Bytes
;;    Uses also cpct_drawLinexxx (+variables) and cpct_geomCommonVariables (+52)
;;
;; (start code)
;;    NOP count includes each [5] CALL instruction; excludes the line subroutine itself.
;;    Case                                     | microSecs (us) 
;;   --------------------------------------------------------------------------------------
;;    N vertices polygon                       | ~(106xN + 27) NOPs + N calls to CallLineMethod
;;   --------------------------------------------------------------------------------------
;; (end code)
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

    ld      (geomStartScreen),hl                ;; [5] Stores Starting Screen adress
    ld      (geomInputPtr),de                   ;; [6] Stores input Point array adress
    ld      a,b                                 ;; [1] A = Pen
    ld      (geomInputColor),a                  ;; [4] Stores pen value
    ld      a,c                                 ;; [1] A = nbPoints
    ld      (geomStep),a                        ;; [4] Stores last point as step iteration
    cp      #3                                  ;; [2] Checks that polygon has at least 3 points
    jr      c,polygon_exit                      ;; [2/3] Exits if not
    ex      de,hl                               ;; [1] HL = CurrentPtr

polygon_loop:
    ; get current point
    ld      e,(hl)                              ;; [2] Retrieve X value
    inc     hl                                  ;; [2] |
    ld      d,(hl)                              ;; [2] |
    ld      (geomX0),de                         ;; [6] Store start X
    inc     hl                                  ;; [2] Retrieve Y value
    ld      e,(hl)                              ;; [2] |
    inc     hl                                  ;; [2] |
    ld      d,(hl)                              ;; [2] |
    inc     hl                                  ;; [2] Set HL = CurrentPtr + 4 = Next point adress
    ld      (geomY0),de                         ;; [6] Store start Y

    ; get next point
    ld      a,(geomStep)                        ;; [4] Retrieve nbInput 
    cp      #1                                  ;; [2] is it last iteration?
    jr      nz,nextPointStore                   ;; [2/3] No: use next point adress

nextPointBase:
    ld      hl,(geomInputPtr)                   ;; [5] Use First point when current point = last

nextPointStore:
    push    hl                                  ;; [4] Preserve Next point adress
    ld      e,(hl)                              ;; [2] Retrieve X value
    inc     hl                                  ;; [2] |
    ld      d,(hl)                              ;; [2] DE = X1
    inc     hl                                  ;; [2] Retrieve Y value
    ld      c,(hl)                              ;; [2] C = Y1

; Prepare line call
    ld      a,(geomInputColor)                  ;; [4] A = Pen color
    ld      b,a                                 ;; [1] B = Color
    push    bc                                  ;; [4] Push color and Y1
    push    de                                  ;; [4] Push X1
    ld      hl,(geomY0)                         ;; [5] Retrieve Y0
    push    hl                                  ;; [4] Push Y0
    ld      hl,(geomStartScreen)                ;; [5] HL = Screen start adress
    ld      de,(geomX0)                         ;; [6] DE = X0
    CallLineMethod                              ;; [5] Use marco to call correct line API

; Increase step and stop if needed
    pop     hl                                  ;; [3] Retrieve Next point adress
    ld      a,(geomStep)                        ;; [4] A = Iteration
    dec     a                                   ;; [1] A = A - 1
    jr      z,polygon_exit                      ;; [2/3] Stops if finished
    ld      (geomStep),a                        ;; [4] Store new iteration

    jp      polygon_loop                        ;; [3] Continue loop

polygon_exit:
    ret                                         ;; [3] Return
