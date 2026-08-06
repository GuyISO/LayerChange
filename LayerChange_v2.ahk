#Requires AutoHotkey v2.0
#SingleInstance Force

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

; ------------------------------------------------------------
; VD.ah2 - 仮想デスクトップ操作ライブラリ (VirtualDesktop)
; 出典: https://github.com/daveM246/AHKMoveToDesktop
; ライセンス: リポジトリ内にライセンス明記なし（利用時は出典元を確認のこと）
#Include "VD.ah2"

; ------------------------------------------------------------
; LayerChange_v2.ahk (AutoHotkey v2)
; 入力検出: 変換/無変換はスキャンコードで受ける（物理キー基準）
; 出力送信: 変換/無変換はVKで送る（IME機能キーとして解釈されやすい）
; 対象環境: JIS配列日本語キーボード専用（変換/無変換や、特有のキー位置に依存）
; ------------------------------------------------------------

; 使い方サマリー
; - 変換キー:   タップで「変換」送信、長押し中は変換レイヤーを有効化。
; - 無変換キー: タップで「無変換」送信、長押し中は無変換レイヤーを有効化。
; - 判定時間:   tap_threshold（初期値 0.25秒）以内に離すとタップ扱い。
; - レイヤー中の主な操作:
;   変換レイヤー   -> 右手はナビゲーション/編集、左手はカーソル移動、手前（下段）は記号入力代替。
;   無変換レイヤー -> 右手はテンキー、左手はデスクトップ操作。

; タップ/長押し判定時間（秒）。
; 値を小さくすると長押しレイヤーに入りやすくなる。
tap_threshold := 0.25

; レイヤー状態（列挙型相当）。
; LAYER_DEFAULT: 通常状態
; LAYER_CONV:    変換レイヤー状態
; LAYER_NONCONV: 無変換レイヤー状態
; LAYER_SPACE:   スペースレイヤー状態
LAYER_DEFAULT := 0
LAYER_CONV := 1
LAYER_NONCONV := 2
LAYER_SPACE := 3
layer_state := LAYER_DEFAULT
is_conv_shift_active := false


; ===========================
; 変換キー: タップ=変換、長押し=レイヤー
; ===========================
; SC079 = 変換キー（この環境で取得済み）
$SC079::{
    global layer_state, tap_threshold, LAYER_DEFAULT, LAYER_CONV, is_conv_shift_active

    ; レイヤー中の競合や、長押し時のオートリピート漏れを防ぐため、ここで状態を弾く
    if (layer_state != LAYER_DEFAULT)
        return

    ; 押下直後に変換レイヤーを有効化。
    layer_state := LAYER_CONV

    ; KeyWait の 'T' オプションでスレショルド時間キー離脱を監視する。
    ; 離された瞬間に 0ms 遅延で即座に復帰し、Send を行う。
    if KeyWait("SC079", "T" tap_threshold) {
        ; タップ: レイヤーを解除して、変換キーを送信する。
        layer_state := LAYER_DEFAULT
        Send "{vk1C}"
    } else {
        ; 長押し: 離されるまでレイヤーを維持する。
        KeyWait "SC079"
        layer_state := LAYER_DEFAULT
        if is_conv_shift_active {
            Send "{Blind}{LShift up}"
            is_conv_shift_active := false
        }
    }
}
; ===========================
; 無変換キー: タップ=無変換、長押し=レイヤー
; ===========================
; SC07B = 無変換キー（この環境で取得済み）
$SC07B::{
    global layer_state, tap_threshold, LAYER_DEFAULT, LAYER_NONCONV

    ; レイヤー中の競合や、長押し時のオートリピート漏れを防ぐため、ここで状態を弾く
    if (layer_state != LAYER_DEFAULT)
        return

    ; 押下直後に無変換レイヤーを有効化。
    layer_state := LAYER_NONCONV

    ; KeyWait の 'T' オプションでスレショルド時間キー離脱を監視する。
    if KeyWait("SC07B", "T" tap_threshold) {
        ; タップ: レイヤーを解除して、無変換キーを送信する。
        layer_state := LAYER_DEFAULT
        Send "{vk1D}"
    } else {
        ; 長押し: 離されるまでレイヤーを維持する。
        KeyWait "SC07B"
        layer_state := LAYER_DEFAULT
    }
}

#HotIf (layer_state = LAYER_DEFAULT)
; ===========================
; スペースキー: タップ=Space、長押し=レイヤー
; InputHook による全キー監視・ロールオーバー制御
; ===========================
$Space::{
    global layer_state, tap_threshold, LAYER_DEFAULT, LAYER_SPACE

    ; すでに別のレイヤーが有効な場合は処理しない
    if (layer_state != LAYER_DEFAULT)
        return

    ; 押下直後にスペースレイヤーを有効化。
    layer_state := LAYER_SPACE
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
            layer_state := LAYER_DEFAULT
            if GetKeyState("LButton")
                Click "Up"
            if GetKeyState("MButton")
                Click "Up", "Middle"
            if GetKeyState("RButton")
                Click "Up", "Right"
        } else {
            ; レイヤー外のキー（Enter等）が押された場合 ➡ 先に Space を送信してロールオーバー復帰
            layer_state := LAYER_DEFAULT
            Send "{Space}"
        }
    }
    ; 2. 他キーが押されずに Space が短時間で離された場合 (タップ)
    else if !GetKeyState("Space", "P") && ((A_TickCount - start_time) < tap_threshold * 1000) {
        layer_state := LAYER_DEFAULT
        Send "{Space}"
    }
    ; 3. タイムアウトして長押しレイヤーモードに入った場合
    else {
        KeyWait "Space"
        layer_state := LAYER_DEFAULT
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

#HotIf

; ===========================
; 変換レイヤー (左手:カーソル / 右手:ナビゲーション / 手前:記号代替)
; ===========================
#HotIf (layer_state = LAYER_CONV)

; --- 数字キー（Ctrl + Shift + 各数字） ---
1::Send "^+1"
2::Send "^+2"
3::Send "^+3"
4::Send "^+4"
5::Send "^+5"
6::Send "^+6"
7::Send "^+7"
8::Send "^+8"
9::Send "^+9"
0::Send "^+0"

; カーソル移動（左手ホーム付近、Vim風 ESDF 配置）。
; W/R は Tab 系、ESDF は方向キーに対応する。
w::{
    ; Shift+Tab: 逆方向フォーカス移動
    Send "+{Tab}"
}
e::Up     ; ↑
r::Tab    ; Tab
s::Left   ; ←
d::Down   ; ↓
f::Right  ; →

; ナビゲーション/編集（右手側）。
q::Escape
a::Enter
u::-
i::Insert
o::Home
p::PgUp
j::Backspace
k::Delete
l::End

; 無変換キー（SC07B）を左Shiftとして使用
$SC07B::{
    global is_conv_shift_active
    is_conv_shift_active := true
    Send "{Blind}{LShift downR}"
}
$SC07B up::{
    global is_conv_shift_active
    if is_conv_shift_active {
        Send "{Blind}{LShift up}"
        is_conv_shift_active := false
    }
}

; SC027 = ; キー（行頭 ; はコメントになるためSCで指定）。
SC027::PgDn

; Shift+1〜9 入力（下段キー zxcvbnm,.）および Shift+^ / Shift+\ 入力（/, \）
z::Send "+1"
x::Send "+2"
c::Send "+3"
v::Send "+4"
b::Send "+5"
n::Send "+6"
m::Send "+7"
,::Send "+8"
.::Send "+9"
SC035::Send "+{^}"  ; / (スラッシュ) キー ➡ Shift + ^
SC073::Send "+{\}"  ; \ (ろ) キー ➡ Shift + \

; 括弧入力（T, Y, G, H）
t::Send "["
y::Send "]"
g::Send "{{}"
h::Send "{}}"

; 未割り当てキーの誤爆防止（無効化）。
; レイヤー中に意図しない文字が入力されるのを防ぐため、
; 割り当て済み以外の文字キー・記号キーをすべて無効化する。
@::return      ; @ キー
[::return      ; [ キー
SC028::return  ; : (コロン) キー
]::return      ; ] キー
#HotIf

; ===========================
; 無変換レイヤー
; ===========================
#HotIf (layer_state = LAYER_NONCONV)

; --- 数字キー（Ctrl + Alt + 各数字） ---
1::Send "^!1"
2::Send "^!2"
3::Send "^!3"
4::Send "^!4"
5::Send "^!5"
6::Send "^!6"
7::Send "^!7"
8::Send "^!8"
9::Send "^!9"
0::Send "^!0"

; --- ウィンドウ操作（左手上段） ---
a::Send "!{F4}"                   ; ウィンドウを閉じる (Alt+F4)
q::Send "{Delete}"                ; Delete キー
w::Send "^!+{Tab}"                ; ウィンドウを逆順に切り替え (Ctrl+Alt+Shift+Tab)
e::Send "{Enter}"                 ; Enter キー
r::Send "^!{Tab}"                 ; ウィンドウを切り替え (Ctrl+Alt+Tab)

; --- 仮想デスクトップ操作（左手ホーム段・下段: VD.ah2 直呼び出し） ---
s::VD.gotoRelativeDesktopNum(-1)             ; 左の仮想デスクトップへ移動
d::Send "#{Tab}"                             ; タスクビュー切り替え
f::VD.gotoRelativeDesktopNum(1)              ; 右の仮想デスクトップへ移動
x::VD.MoveWindowToRelativeDesktopNum("A", -1) ; アクティブウィンドウを左デスクトップへ移動
c::VD.MoveWindowToRelativeDesktopNum("A", 1)  ; アクティブウィンドウを右デスクトップへ移動
z::{                                         ; ウィンドウを左デスクトップへ移動して追従
    VD.MoveWindowToRelativeDesktopNum("A", -1)
    VD.gotoRelativeDesktopNum(-1)
}
v::{                                         ; ウィンドウを右デスクトップへ移動して追従
    VD.MoveWindowToRelativeDesktopNum("A", 1)
    VD.gotoRelativeDesktopNum(1)
}

; テンキー入力（ホームポジション寄り配置）。
m::Numpad1
,::Numpad2
.::Numpad3
j::Numpad4
k::Numpad5
l::Numpad6
u::Numpad7
i::Numpad8
o::Numpad9

; 特殊記号・文字入力
; n は =
n::Send "{=}"
; h は :
h::Send "{:}"
; p は テンキーの - (NumpadSub)
p::Send "{NumpadSub}"
; ; (セミコロンキー=SC027) は テンキーの + (NumpadAdd)
SC027::Send "{NumpadAdd}"
; : (コロンキー=SC028) は テンキーの * (NumpadMult)
SC028::Send "{NumpadMult}"
; / (スラッシュキー=SC035) は テンキーの / (NumpadDiv)
SC035::Send "{NumpadDiv}"
; かなキー (SC070) は テンキーの . (NumpadDot)
SC070::Send "{NumpadDot}"

; 無変換レイヤー中のみ、変換キー（SC079）を Numpad0 として使う。
; グローバルの $SC079:: より優先させるために $ フックをつけて明示的に Send を呼ぶ
$SC079::Send "{Numpad0}"

; 未割り当てキーの誤爆防止（無効化）
t::return      ; T キー
y::return      ; Y キー
g::return      ; G キー
b::return      ; B キー
@::return      ; @ キー
[::return      ; [ キー
]::return      ; ] キー
SC073::Send "{_}"  ; \ (ろキー、キーボード右下)
#HotIf

; ===========================
; スペースレイヤー
; ===========================
#HotIf (layer_state = LAYER_SPACE)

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
SC07B::Send "#!{Space}"   ; Win+Alt+Space
SC079::Send "^#!{Space}"  ; Ctrl+Win+Alt+Space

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
SC028::return  ; : (コロン)
SC035::return  ; /
@::return
[::return
]::return
SC073::return  ; \ (ろキー)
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
