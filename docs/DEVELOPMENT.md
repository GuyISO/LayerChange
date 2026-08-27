# 開発者ガイド (Development Guide)

本ドキュメントでは、**LayerChange_v2** のリポジトリ構造、開発・ビルド環境、キーマップ画像の生成方法、コードのカスタマイズ、および Git タグによる自動リリース運用について解説します。

---

## 📁 プロジェクト構成

```
LayerChange/
├── LayerChange_v2.ahk         # 変換・無変換レイヤー用 AutoHotkey v2 スクリプト
├── SpaceLayer.ahk             # スペースレイヤー用 AutoHotkey v2 スクリプト
├── generate_keymaps.py        # キーマップ画像（PNG）を自動生成する Python スクリプト
├── VD.ah2                     # 仮想デスクトップ操作用ライブラリ (VirtualDesktop)
├── images/                    # generate_keymaps.py が出力するキーマップ画像格納フォルダ
│   ├── keymap_conv.png        # 変換レイヤーのキーマップ画像
│   ├── keymap_nonconv.png     # 無変換レイヤーのキーマップ画像
│   └── keymap_space.png       # スペースレイヤーのキーマップ画像
├── .github/
│   └── workflows/
│       └── release.yml        # GitタグPush時に .exe を自動ビルド・リリースするワークフロー
├── .cursorrules               # AI 開発支援ツール向けのプロジェクトルール定義
├── docs/
│   └── DEVELOPMENT.md         # 開発者向けドキュメント（本ファイル）
└── README.md                  # ユーザー向けメインドキュメント
```

---

## 🛠️ 開発前提環境

スクリプトの修正や手動ビルド、キーマップ画像の生成を行う場合は以下の環境を用意してください。

### AutoHotkey 開発環境
- **Windows OS**
- **AutoHotkey v2.x**
- **Ahk2Exe** （`.ahk` を `.exe` にコンパイルする場合）
- **JIS配列（日本語）キーボード** （変換キー `SC079` / 無変換キー `SC07B` のキーコードに依存）

### 画像生成環境（オプション）
キーマップ画像（`images/*.png`）を更新する場合に必要です。
- **Python 3.x**
- **Pillow (PIL)** (`pip install pillow`)

---

## 🎨 キーマップ画像の自動生成 (`generate_keymaps.py`)

キー定義を変更した場合は、以下の手順で視覚的なキーマップ画像を再生成できます。

```bash
# 必要ライブラリのインストール
pip install pillow

# キーマップ画像の生成実行
python generate_keymaps.py
```

実行すると `images/` ディレクトリ配下に以下の画像が自動出力・上書きされます：
- `images/keymap_conv.png` （変換レイヤー）
- `images/keymap_nonconv.png` （無変換レイヤー）
- `images/keymap_space.png` （スペースレイヤー）

---

## ⚙️ スクリプトのカスタマイズ

`LayerChange_v2.ahk` 内の主要な設定項目です。

### 1. タップ / 長押しの判定時間調整
長押し（レイヤー有効化）とタップ（通常のキー送信）の判定時間を調整できます。

```autohotkey
tap_threshold := 0.25  ; 単位: 秒 (デフォルトは 0.25 秒)
```
- 時間を小さくする（例: `0.18`）: より素早く長押しレイヤーに移行できますが、タップ操作時の判定がシビアになります。
- 時間を大きくする（例: `0.30`）: タップ入力が確実になりますが、レイヤー切り替えに少し長押しが必要になります。

### 2. キーのスキャンコードの変更
キーボードや配列によって変換・無変換キーのスキャンコードが異なる場合は、定義箇所を変更します。

```autohotkey
; 変換キーと無変換キーのスキャンコード定義
; JIS配列標準: 変換=SC079, 無変換=SC07B
SC079:: ...
SC07B:: ...
```

### 3. キーマップ定義の変更
各レイヤー内のホットキー定義（例: `e` キーに `Up` を割り当てる等）は `LayerChange_v2.ahk` 内で直感的に変更可能です。

> [!NOTE]
> 未割り当てのアルファベットキー等は誤爆防止のためにレイヤー有効化中無効化（`Return`）されています。新しいキーを追加する場合は該当キーの定義を書き換えてください。

---

## 🚀 バージョン管理とリリース運用

本プロジェクトでは Git タグを用いた **セマンティックバージョニング（vX.Y.Z）** によりバージョン管理を行っています。

### バージョン命名規則
- **`vX.Y.Z` 形式**（例: `v1.0.0`, `v1.1.0`）
  - **`X` (Major)**: 互換性のない大きな改修や大幅なキーバインド変更
  - **`Y` (Minor)**: 新機能の追加、新しいレイヤーや操作キーの追加
  - **`Z` (Patch)**: バグ修正、タイポ修正、ドキュメントの調整

---

### リリース手順（Git タグによる全自動化）

`.github/workflows/release.yml` により、Git タグを Push するだけで GitHub Actions が自動起動し、`.exe` のコンパイルと GitHub Release の作成が完了します。

1. **変更をコミットしてメインブランチへ Push**:
   ```bash
   git add .
   git commit -m "feat: xxx機能の追加"
   git push origin main
   ```

2. **リリース用のバージョンタグを作成して Push**:
   ```bash
   git tag v1.0.0
   git push origin v1.0.0
   ```

3. **GitHub Actions による自動処理**:
   - `LayerChange_v2.ahk` および `SpaceLayer.ahk` を最新の Ahk2Exe で `.exe` にコンパイル
   - GitHub Releases ページに `v1.1.0` 等のリリースノートを自動生成
   - 添付アセットとして `LayerChange_v2.exe` / `LayerChange_v2.ahk` / `SpaceLayer.exe` / `SpaceLayer.ahk` を自動アタッチ

---

### （参考）手動でビルド・リリースする場合

CI/CDを使わずにローカル環境でビルド・リリースを作成する場合の手順です。

1. **Ahk2Exe によるコンパイル**:
   - Ahk2Exe を起動
   - `LayerChange_v2.ahk` ➡ `LayerChange_v2.exe`
   - `SpaceLayer.ahk` ➡ `SpaceLayer.exe`

2. **GitHub CLI によるリリース作成**:
   ```bash
   gh release create v1.1.0 LayerChange_v2.exe LayerChange_v2.ahk SpaceLayer.exe SpaceLayer.ahk --title "v1.1.0" --generate-notes
   ```
