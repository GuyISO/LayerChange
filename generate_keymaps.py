# ------------------------------------------------------------
# generate_keymaps.py
# キーマップ画像の自動生成スクリプト
#
# LayerChange_v2.ahk および SpaceLayer.ahk で定義されている
# 変換 / 無変換 / スペースレイヤーのキー割り当てを、
# JIS配列キーボード風の画像として出力する。
#
# 依存: Python 3.x, Pillow (pip install Pillow)
# 出力: images/keymap_conv.png, images/keymap_nonconv.png, images/keymap_space.png
# 実行: python generate_keymaps.py
# ------------------------------------------------------------

import os
from PIL import Image, ImageDraw, ImageFont

# --- JIS配列キーボードの物理キー配列 ---
# rows: 数字行〜文字行の4行分（上から順）
# space_row: スペースバーを含む最下段
rows = [
    ['E/J', '1', '2', '3', '4', '5', '6', '7', '8', '9', '0', '-', '^', '￥', 'BS'],
    ['Tab', 'Q', 'W', 'E', 'R', 'T', 'Y', 'U', 'I', 'O', 'P', '@', '['],
    ['Caps', 'A', 'S', 'D', 'F', 'G', 'H', 'J', 'K', 'L', ';', ':', ']'],
    ['Shift', 'Z', 'X', 'C', 'V', 'B', 'N', 'M', ',', '.', '/', '\\', 'Shift(R)']
]
space_row = ['Ctrl', 'Win', 'Alt', '無変換', 'Space', '変換', 'KANA', 'Alt(R)', 'Fn', 'Ctrl(R)']

# --- 描画パラメータ（単位: ピクセル） ---
key_w, key_h = 130, 130  # 1Uキーの幅と高さ
pad = 12                  # キー間の余白
start_x, start_y = 100, 240  # キーボード描画の開始座標（左上基準）

# 標準キー幅(1U)に対する各キーの幅倍率
# 例: 'Tab': 1.6 → Tabキーは 1U の 1.6 倍の幅で描画
key_widths = {
    'E/J': 1.2, 'BS': 1.2,
    'Tab': 1.6,
    'Caps': 1.8,
    'Shift': 2.4, 'Shift(R)': 2.0,
    'Ctrl': 1.4, 'Win': 1.2, 'Alt': 1.2, '無変換': 1.5,
    'Space': 3.5,
    '変換': 1.5, 'KANA': 1.2, 'Alt(R)': 1.2, 'Fn': 1.2, 'Ctrl(R)': 1.4,
}

# --- レイヤーごとのキー割り当て辞書 ---
# キー名 → 画像上に表示するアクション文字列
# '\n' で改行すると、画像内のアクションラベルが複数行になる

# 変換レイヤー: 左手カーソル操作 / 右手ナビゲーション / 手前：記号代替
map_conv = {
    '1': 'C+S+1', '2': 'C+S+2', '3': 'C+S+3', '4': 'C+S+4', '5': 'C+S+5',
    '6': 'C+S+6', '7': 'C+S+7', '8': 'C+S+8', '9': 'C+S+9', '0': 'C+S+0',
    'W': 'S+Tab', 'E': 'Up', 'R': 'Tab', 'T': '[', 'Y': ']', 'U': '-', 'I': 'Insert', 'O': 'Home', 'P': 'PgUp',
    'S': 'Left', 'D': 'Down', 'F': 'Right', 'G': '{', 'H': '}', 'J': 'Bksp', 'K': 'Del', 'L': 'End', ';': 'PgDn',
    'Z': 'S+1', 'X': 'S+2', 'C': 'S+3', 'V': 'S+4', 'B': 'S+5',
    'N': 'S+6', 'M': 'S+7', ',': 'S+8', '.': 'S+9', '/': 'S+^', '\\': 'S+\\',
    'Q': 'Esc', 'A': 'Enter',
    '無変換': 'LShift', '変換': '(Layer)'
}

# 無変換レイヤー: 左手ウィンドウ・仮想デスクトップ操作 / 右手テンキー代替
map_nonconv = {
    '1': 'C+A+1', '2': 'C+A+2', '3': 'C+A+3', '4': 'C+A+4', '5': 'C+A+5',
    '6': 'C+A+6', '7': 'C+A+7', '8': 'C+A+8', '9': 'C+A+9', '0': 'C+A+0',
    'S': 'Desk L', 'D': 'TaskView', 'F': 'Desk R',
    'X': '窓を左\nへ送る', 'C': '窓を右\nへ送る',
    'Z': '窓と共\nに左へ', 'V': '窓と共\nに右へ',
    'A': 'Alt\nF4', 'Q': 'Del', 'W': 'C+A+S\nTab', 'E': 'Enter', 'R': 'C+A\nTab',
    'M': 'Num1', ',': 'Num2', '.': 'Num3',
    'J': 'Num4', 'K': 'Num5', 'L': 'Num6',
    'U': 'Num7', 'I': 'Num8', 'O': 'Num9',
    'H': ':', 'N': '=', 'P': 'Num-', ';': 'Num+', ':': 'Num*', '/': 'Num/', '\\': '_',
    '無変換': '(Layer)', '変換': 'Num0', 'KANA': 'Num.'
}

# スペースレイヤー: マウス操作・ナビゲーション (スペースキー長押しで起動)
map_space = {
    '1': 'A+S+1', '2': 'A+S+2', '3': 'A+S+3', '4': 'A+S+4', '5': 'A+S+5',
    '6': 'A+S+6', '7': 'A+S+7', '8': 'A+S+8', '9': 'A+S+9', '0': 'A+S+0',
    'Q': 'Esc', 'W': 'S+Tab', 'E': 'Mouse\nUp', 'R': 'Tab',
    'A': 'Enter', 'S': 'Mouse\nLeft', 'D': 'Mouse\nDown', 'F': 'Mouse\nRight',
    'U': 'Scroll\nLeft', 'I': 'Scroll\nUp', 'O': 'Scroll\nRight',
    'J': 'LClick', 'K': 'MClick', 'L': 'RClick',
    ',': 'Scroll\nDown',
    'M': 'MBack', '.': 'MForward',
    '無変換': 'W+A+Space', '変換': 'C+W+A\nSpace',
    'Space': '(Layer)'
}

def load_font(size, bold=False):
    """指定サイズのフォントを読み込む。

    日本語表示に対応するため、メイリオ → MSゴシック → Arial の順にフォールバックする。
    いずれも見つからない場合は Pillow のデフォルトフォントを返す。

    Args:
        size: フォントサイズ（ピクセル）
        bold: True の場合はボールド体を優先する
    """
    # フォールバック順: メイリオ(日本語最優先) → MSゴシック → Arial(英語のみ)
    names = ["meiryob.ttc", "msgothic.ttc", "arialbd.ttf"] if bold else ["meiryo.ttc", "msgothic.ttc", "arial.ttf"]
    for f in names:
        try:
            return ImageFont.truetype(f, size)
        except:
            pass
    return ImageFont.load_default()

def draw_layout(title, subtitle, mapping, filename):
    """JIS配列キーボードのレイヤーキーマップ画像を生成・保存する。

    Args:
        title:    画像上部に表示するレイヤー名（例: "Convert Layer - 変換レイヤー"）
        subtitle: タイトル下に表示する補足説明
        mapping:  キー名→アクション文字列の辞書（map_conv / map_nonconv）
        filename: 出力先ファイルパス（例: "images/keymap_conv.png"）
    """
    # --- 配色定義（Realforce風の落ち着いたデザイン） ---
    color_bg = '#121212'           # 画像全体の背景（ダークグレー）
    color_board = '#E8EBEF'        # キーボード筐体（Realforce風ホワイトグレー）
    color_key_normal = '#FFFFFF'   # 通常キーの背景
    color_key_grey = '#EAEAEA'     # 修飾キー（Tab, Shift等）の背景
    color_key_active = '#0078D7'   # 割り当て済みキーの背景（Windows Blue）
    color_key_mod = '#D83B01'      # レイヤー起動キーの背景（オレンジ）
    color_key_remap = '#7C3AED'    # 全局リマップキーの背景（パープル）
    color_text = '#333333'         # 通常テキスト
    color_text_active = '#FFFFFF'  # 割り当て済みキーのテキスト
    color_subtext = '#FFE000'      # アクションラベル（黄色）

    title_font = load_font(64, bold=True)
    lbl_font = load_font(36)
    act_font = load_font(32, bold=True)

    img_w = 2400
    img_h = 1160
    img = Image.new('RGB', (img_w, img_h), color=color_bg)
    d = ImageDraw.Draw(img)
    
    d.text((start_x, 60), title, fill='#FFFFFF', font=title_font)
    if subtitle:
        d.text((start_x, 140), subtitle, fill='#CCCCCC', font=lbl_font)
    
    board_rect = [start_x-40, start_y-40, img_w-80, img_h-80]
    d.rounded_rectangle(board_rect, radius=30, fill=color_board, outline='#C0C0C0', width=4)

    current_y = start_y
    enter_x, enter_y = 0, 0
    
    for r_idx, row in enumerate(rows):
        current_x = start_x
        for key in row:
            w_mult = key_widths.get(key, 1.0)
            w = key_w * w_mult + max(0, w_mult - 1) * pad
            
            # 修飾キー判定: キー名が2文字以上かつ BS/E/J 以外は修飾キー扱い
            is_grey = len(key) > 1 and key not in ['BS', 'E/J']
            
            if key in mapping:
                action_val = mapping[key]
                # 割り当てキーの色分け
                if action_val.startswith('(Remap)'):
                    fill_color = color_key_remap
                else:
                    fill_color = color_key_active
                txt_color = color_text_active
            else:
                # 文字キー行(1-3行目)のマッピングされていないキー → グレーアウト
                is_disabled_target = (r_idx in [1, 2, 3]) and (not is_grey)
                if is_disabled_target:
                    fill_color = '#B8BEC4'  # 未割り当てキーの背景
                    txt_color = '#888D94'   # 未割り当てキーのテキスト
                else:
                    fill_color = color_key_grey if is_grey else color_key_normal
                    txt_color = color_text
            
            d.rounded_rectangle([current_x, current_y, current_x+w, current_y+key_h], radius=16, fill=fill_color, outline='#A0A5A9' if fill_color == '#B8BEC4' else '#BBBBBB', width=2)
            d.text((current_x + 16, current_y + 16), key, fill=txt_color, font=lbl_font)
            
            if key in mapping:
                # アクションラベルの描画（'\n' 区切りで複数行に対応）
                lines = mapping[key].split('\\n')
                action_y = current_y + 60
                for line in lines:
                    d.text((current_x + 16, action_y), line, fill=color_subtext, font=act_font)
                    action_y += 34
                
            current_x += w + pad
            
        # JIS Enterキーは2段目の右端に位置するため、この行の描画完了後に座標を記録
        if r_idx == 1:
            enter_x = current_x
            enter_y = current_y
        
        current_y += key_h + pad

    # JIS Enterキーの描画（実際はL字型だが、簡易的に2行分の縦長矩形で表現）
    e_w1, e_h1 = key_w * 1.8, key_h * 2 + pad
    d.rounded_rectangle([enter_x, enter_y, enter_x+e_w1, enter_y+e_h1], radius=16, fill=color_key_grey, outline='#BBBBBB', width=2)
    d.text((enter_x + 30, enter_y + 40), "Enter", fill=color_text, font=lbl_font)

    # Space Row (Row 5)
    current_x = start_x
    for key in space_row:
        w_mult = key_widths.get(key, 1.0)
        w = key_w * w_mult + max(0, w_mult - 1) * pad

        fill_color = color_key_grey
        if key in mapping:
            action_val = mapping[key]
            if action_val == '(Layer)':
                fill_color = color_key_mod
            elif action_val.startswith('(Remap)'):
                fill_color = color_key_remap
            else:
                fill_color = color_key_active
            
        txt_color = color_text_active if key in mapping else color_text
        
        d.rounded_rectangle([current_x, current_y, current_x+w, current_y+key_h], radius=16, fill=fill_color, outline='#BBBBBB', width=2)
        d.text((current_x + 16, current_y + 16), key, fill=txt_color, font=lbl_font)
        if key in mapping:
             lines = mapping[key].split('\\n')
             action_y = current_y + 60
             for line in lines:
                 d.text((current_x + 16, action_y), line, fill=color_subtext, font=act_font)
                 action_y += 34
             
        current_x += w + pad

    img.save(filename)
    print(f"Saved {filename}")

# --- メイン実行部 ---
if __name__ == "__main__":
    os.makedirs("images", exist_ok=True)

    subtitle_conv = "左手：カーソル操作 / 右手：ナビゲーション / 手前：記号代替"
    draw_layout("Convert Layer - 変換レイヤー", subtitle_conv, map_conv, "images/keymap_conv.png")

    subtitle_nonconv = "左手：ウィンドウ・仮想デスクトップ操作 / 右手：テンキー代替"
    draw_layout("Non-Convert Layer - 無変換レイヤー", subtitle_nonconv, map_nonconv, "images/keymap_nonconv.png")

    subtitle_space = "マウス操作"
    draw_layout("Space Layer - スペースレイヤー", subtitle_space, map_space, "images/keymap_space.png")
