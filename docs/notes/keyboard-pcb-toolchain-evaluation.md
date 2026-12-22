# 自作キーボード向け PCB 設計ツールチェーンの検討

- Date: 2026-12-22
- 出典: [KiCad](https://www.kicad.org/) / [Ergogen](https://docs.ergogen.xyz/) / [Freerouting](https://github.com/freerouting/freerouting) / [tscircuit](https://tscircuit.com/) / [atopile](https://atopile.io/) / [SolidCraft](https://solidcraft.io/) / commit `d7b4c44`

自作キーボードの PCB 設計を AI エージェント経由で自動化し、SolidCraft で作るケース・プレートと組み合わせて確認するためのツール候補と構成案を残す。導入はまだ保留し、再検討時に同じ調査を繰り返さないための記録。

## 要件

- 基板の部品配置と配線を AI エージェント経由で自動化したい。
- 回路の不備や設計ミスを機械的に検証したい。
- PCB の 3D モデルを SolidCraft へ取り込み、ケースやプレートと干渉確認したい。

## 候補の比較

- **Ergogen + KiCad + Freerouting**: 自作キーボード特化の構成。Ergogen が YAML からキー配列・角度・基板外形・プレート用 DXF・KiCad 用 PCB を生成し、Freerouting の CLI で自動配線して KiCad へ戻す。KiCad は自作キーボード界隈のデファクトで、スイッチやソケットの既存フットプリントが豊富。
- **tscircuit**: TypeScript / React（TSX）で回路・部品配置・自動配線・3D・ガーバー出力までをコードで完結させる OSS。AI エージェントの完結ループに最も近く、キーマトリックスもループで記述できる。KiCad ほど既存キーボード部品ライブラリは揃っていない。
- **atopile + KiCad**: Python 風の `.ato` 言語で回路と部品選定を宣言的に書き、KiCad プロジェクトへコンパイルする OSS。接続ミスや部品選定をコンパイル時に弾けるが、物理レイアウトと配線は KiCad 側で行う。
- **KiCad 単体 + MCP / `kicad-cli`**: KiCad の S 式ファイルを直接扱い、`kicad-cli` やコミュニティ製 MCP サーバー経由で操作・検証する構成。ただし `.kicad_sch` / `.kicad_pcb` は長大で UUID や座標の整合が壊れやすく、キー配置や角度計算を AI に直接書かせる負担が大きい。KiCad 標準の自動配線も無い。

## 有力な構成案

実用面では **Ergogen + KiCad（`kicad-cli`）+ Freerouting + SolidCraft** が破綻しにくい。

1. **配置と外形**: AI エージェントが Ergogen の YAML を書き、`.kicad_pcb` とプレート用 DXF を生成する。
2. **自動配線**: KiCad から Specctra DSN を書き出し、Freerouting CLI で配線して KiCad に戻す。
3. **不備のチェック**: `kicad-cli sch erc` で未接続やショートを、`kicad-cli pcb drc` でクリアランス違反や未配線ネットを検証する。あわせてファームウェア（QMK / ZMK）のピン割り当てとビルドを確認する。
4. **3D 組み合わせ表示**: `kicad-cli pcb export step` で部品付き PCB の STEP ファイルを出力し、SolidCraft の STEP インポートとアセンブリ機能でケース・プレートと合わせて干渉を確認する。

マイコン＋USB 通信＋キーマトリックス全体の動作を SPICE で再現するのは現実的ではない。Seeed XIAO RP2040 や Pro Micro のような既製マイコンボードを前提にすれば、電源・USB・クロック周りの設計ミスを避けられ、ERC / DRC とネットリスト検証だけで初回から動く確率を上げられる。

## 未確認

- 実機での各ツールの導入と、Ergogen → KiCad → Freerouting → `kicad-cli pcb export step` → SolidCraft 取り込みの一連の動作確認。
- Antigravity の公式プラグイン `CAD and Simulation`（`antigravity-plugins-official/plugin/cad`）でどこまで代替・補助できるか。
