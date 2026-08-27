#Requires AutoHotkey v2.0
#SingleInstance Force

; ------------------------------------------------------------
; SpaceLayer.ahk
; 概要: スペースキー長押しによるマウス操作・ナビゲーションレイヤー処理スクリプト
; 前提条件: AutoHotkey v2.0 以上、JIS配列キーボード想定
; ------------------------------------------------------------

; --- パフォーマンス最適化設定 ---
; ListLines 0 / KeyHistory 0: デバッグ用ログを無効化し、メモリ消費と処理遅延を抑える。
; SendMode "Input": 最も高速かつ信頼性の高いキー送信方式を使用する。
; #WinActivateForce: ウィンドウのアクティブ化を強制し、確実に前面に出す。
; ProcessSetPriority "H": プロセス優先度を高に設定し、キー入力の取りこぼしを防ぐ。
; SetWinDelay -1 / SetControlDelay -1: ウィンドウ・コントロール操作の遅延を撤廃する。
ListLines 0
SendMode "Input"
SetWorkingDir A_ScriptDir
KeyHistory 0
#WinActivateForce

ProcessSetPriority "H"
SetWinDelay -1
SetControlDelay -1
CoordMode "Mouse", "Screen"

; 使い方サマリー
; - スペースキー: タップで「Space」送信、長押し中はスペースレイヤー（マウス・ナビゲーション等）を有効化。
; - 判定時間:   tap_threshold（初期値 0.25秒）以内に離すとタップ扱い。

tap_threshold := 0.25
is_space_layer_active := false

; ===========================
; スペースキー: タップ=Space、長押し=レイヤー
; InputHook による全キー監視・ロールオーバー制御
; ===========================
$Space::{
    global is_space_layer_active, tap_threshold

    if is_space_layer_active
        return

    is_space_layer_active := true
    start_time := A_TickCount

    ; 全キー監視用の InputHook
    ih := InputHook("L1 T" tap_threshold)
    ih.KeyOpt("{All}", "E") ; 全物理キーを EndKey として登録
    ih.Start()

    ; Space が指から離されるか、他キーが押されるか、タイムアウトするまでループ監視
    while GetKeyState("Space", "P") && ih.InProgress {
        Sleep 5
    }
    ih.Stop()

    ; 1. タイムアウト前に別のキーが押された場合 (ロールオーバーまたはレイヤー入力)
    if (ih.EndReason == "EndKey") {
        end_key := ih.EndKey
        if IsSpaceLayerKey(end_key) {
            ; スペースレイヤー内の定義キーが押された場合 ➡ レイヤー操作として継続
            KeyWait "Space"
            is_space_layer_active := false
            if GetKeyState("LButton")
                Click "Up"
            if GetKeyState("MButton")
                Click "Up", "Middle"
            if GetKeyState("RButton")
                Click "Up", "Right"
        } else {
            ; レイヤー外のキー（Enter等）が押された場合 ➡ 先に Space を送信してロールオーバー復帰
            is_space_layer_active := false
            Send "{Space}"
        }
    }
    ; 2. 他キーが押されずに Space が短時間で離された場合 (タップ)
    else if !GetKeyState("Space", "P") && ((A_TickCount - start_time) < tap_threshold * 1000) {
        is_space_layer_active := false
        Send "{Space}"
    }
    ; 3. タイムアウトして長押しレイヤーモードに入った場合
    else {
        KeyWait "Space"
        is_space_layer_active := false
        if GetKeyState("LButton")
            Click "Up"
        if GetKeyState("MButton")
            Click "Up", "Middle"
        if GetKeyState("RButton")
            Click "Up", "Right"
    }
}

; Enter / NumpadEnter の OS 直送を防ぎ、SendInput キューを並列同期させるフック
$Enter::Send "{Enter}"
$NumpadEnter::Send "{NumpadEnter}"

; ===========================
; スペースレイヤー
; ===========================
#HotIf is_space_layer_active

; --- 数字キー（Alt + Shift + 各数字） ---
1::Send "!+1"
2::Send "!+2"
3::Send "!+3"
4::Send "!+4"
5::Send "!+5"
6::Send "!+6"
7::Send "!+7"
8::Send "!+8"
9::Send "!+9"
0::Send "!+0"

; --- キーナビゲーション ---
q::Escape
w::{
    Send "+{Tab}"
}
r::Tab
a::Enter

; --- マウスカーソル移動（同時押し斜め移動＆徐々に加速） ---
e::MoveMouse()
s::MoveMouse()
d::MoveMouse()
f::MoveMouse()

; --- マウスクリック（長押し・ドラッグ対応） ---
$j::{
    if !GetKeyState("LButton")
        Click "Down"
}
$j up::{
    Click "Up"
}

$k::{
    if !GetKeyState("MButton")
        Click "Down", "Middle"
}
$k up::{
    Click "Up", "Middle"
}

$l::{
    if !GetKeyState("RButton")
        Click "Down", "Right"
}
$l up::{
    Click "Up", "Right"
}

; --- マウススクロール（上下左右） ---
i::Send "{WheelUp}"
,::Send "{WheelDown}"      ; キー表記: <
u::Send "{WheelLeft}"      ; キー表記: U
o::Send "{WheelRight}"     ; キー表記: O

; --- ブラウザ操作（戻る・進む） ---
m::Click "X1"              ; 戻る
.::Click "X2"              ; 進む

; --- システム操作（無変換・変換） ---
SC07B::Send "#!{Space}"   ; SC07B = 無変換キー ➡ Win+Alt+Space
SC079::Send "^#!{Space}"  ; SC079 = 変換キー ➡ Ctrl+Win+Alt+Space

; --- 未割り当てキーの誤爆防止（無効化） ---
t::return
y::return
p::return
h::return
z::return
x::return
c::return
v::return
b::return
n::return
SC028::return  ; SC028 = : (コロン) キー
SC035::return  ; SC035 = / (スラッシュ) キー
@::return
[::return
]::return
SC073::return  ; SC073 = \ (ろ) キー
#HotIf

; ===========================
; ヘルパー関数
; ===========================
; E/S/D/F 同時押しによる斜め移動と徐々に加速する処理を行う
MoveMouse() {
    static is_moving := false
    if is_moving
        return
    is_moving := true

    speed := 3.0         ; 開始速度（細かい操作がしやすい低速）
    max_speed := 50.0    ; 最大速度（画面全体を素早く移動）
    acceleration := 0.7  ; 1ループ（10ms）ごとの加速量

    accumX := 0.0
    accumY := 0.0

    while GetKeyState("e", "P") || GetKeyState("s", "P") || GetKeyState("d", "P") || GetKeyState("f", "P") {
        dx := 0
        dy := 0

        if GetKeyState("e", "P") ; 上
            dy -= 1
        if GetKeyState("d", "P") ; 下
            dy += 1
        if GetKeyState("s", "P") ; 左
            dx -= 1
        if GetKeyState("f", "P") ; 右
            dx += 1

        if (dx != 0 || dy != 0) {
            ; 斜め移動時の速度補正 (1 / sqrt(2) ≒ 0.7071)
            factor := (dx != 0 && dy != 0) ? 0.7071 : 1.0
            accumX += dx * factor * speed
            accumY += dy * factor * speed

            moveX := Integer(accumX)
            moveY := Integer(accumY)

            if (moveX != 0 || moveY != 0) {
                accumX -= moveX
                accumY -= moveY
                ; WinAPI mouse_event を使用し、DPIスケーリング（表示倍率の差）の影響を受けずに相対移動させる
                DllCall("user32\mouse_event", "UInt", 0x0001, "Int", moveX, "Int", moveY, "UInt", 0, "UPtr", 0)
            }
        } else {
            accumX := 0.0
            accumY := 0.0
        }

        if (speed < max_speed) {
            speed += acceleration
        }

        Sleep 10
    }
    is_moving := false
}

; スペースレイヤーのアクション・無効化対象キー判定
IsSpaceLayerKey(keyName) {
    static keys := Map(
        "1",1, "2",1, "3",1, "4",1, "5",1, "6",1, "7",1, "8",1, "9",1, "0",1,
        "q",1, "w",1, "e",1, "r",1, "t",1, "y",1, "u",1, "i",1, "o",1, "p",1,
        "a",1, "s",1, "d",1, "f",1, "g",1, "h",1, "j",1, "k",1, "l",1,
        "z",1, "x",1, "c",1, "v",1, "b",1, "n",1, "m",1, ",",1, ".",1, "/",1,
        "@",1, "[",1, "]",1, ";",1, ":",1, "\",1, "sc07b",1, "sc079",1
    )
    return keys.Has(StrLower(keyName))
}
