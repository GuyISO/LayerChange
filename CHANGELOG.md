# Changelog

このプロジェクトのすべての主要な変更点を記録します。  
フォーマットは [Keep a Changelog](https://keepachangelog.com/ja/1.1.0/) に基づいています。  
バージョニングは [Semantic Versioning](https://semver.org/lang/ja/) に準拠しています。

## [Unreleased]

## [v1.1.0] - 2026-08-27

### Changed
- **スペースレイヤーの独立スクリプト化**: 挙動の安定化と保守性向上のため、スペースレイヤーを `SpaceLayer.ahk` として別ファイルに分離。 `LayerChange_v2.ahk` を変換・無変換レイヤー専用スクリプトとして軽量化。

## [v1.0.1] - 2026-08-06

### Fixed
- **スペースキー入力・確定順序の逆転バグを修正**: `InputHook` アーキテクチャによる全キー監視と `Enter` フックを追加し、スペース離脱直後およびロールオーバー時の Enter 入力でひらがなのまま確定される問題やスペース入力の遅延・順序逆転を解決。

## [v1.0.0] - 2026-07-30

### Added
- **変換レイヤー**: 変換キー長押しでカーソル移動・ナビゲーション・記号入力を実現
- **無変換レイヤー**: 無変換キー長押しでテンキー入力・仮想デスクトップ操作を実現
- **スペースレイヤー**: スペースキー長押しでマウス操作・スクロール・ブラウザ操作を実現
- **タップ/長押し判定**: 変換・無変換・スペースキーのタップと長押しを自動判定（閾値: 0.25秒）
- **マウスエミュレーション**: E/S/D/F キーによる斜め移動対応・加速機能付きマウス移動
- **仮想デスクトップ操作**: VD.ah2 ライブラリを活用したデスクトップ間移動・ウィンドウ転送
- **キーマップ画像自動生成**: `generate_keymaps.py` による JIS配列ベースのキーマップ画像出力
- **GitHub Actions 自動リリース**: Git タグ Push で `.exe` を自動ビルド・リリース

[v1.1.0]: https://github.com/GuyISO/LayerChange/releases/tag/v1.1.0
[v1.0.1]: https://github.com/GuyISO/LayerChange/releases/tag/v1.0.1
[v1.0.0]: https://github.com/GuyISO/LayerChange/releases/tag/v1.0.0
