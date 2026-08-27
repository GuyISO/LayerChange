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
LAYER_DEFAULT := 0
LAYER_CONV := 1
LAYER_NONCONV := 2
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

