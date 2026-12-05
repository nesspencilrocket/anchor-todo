# AnchorTodo

**開発中 · v0.1.0**

画面の隅に置いて使える、小さな常駐 Todo アプリを作っています。Windows 10 / 11 x64 を対象に、Rust 2021 と Win32 API で単体のポータブル実行ファイルを目指します。

手元の試作をもとに、機能を小さな PR に分けて導入している段階です。

## いまの進み具合

- [x] Rust 2021 のプロジェクトを用意
- [x] Windows x64 向けに AnchorTodo.exe をビルド
- [x] Windows GUI サブシステムを指定
- [x] リリースビルドのサイズ最適化
- [x] MSVC ランタイムの静的リンク
- [ ] Win32 ウィンドウの表示とメッセージループ
- [ ] タスクの入力・表示・完了
- [ ] Markdown への保存と外部編集の反映
- [ ] ホットキーと通知領域のアイコン
- [ ] テーマ切り替え・名前の編集・ドラッグでの並べ替え
- [ ] 最前面・最後面の切り替え

現在の実行ファイルは、起動して終了する最小構成です。次の PR で windows-rs を使い、ウィンドウを表示して操作を受け取るところまで進めます。

## ビルド

Windows 上で、次の開発環境を使います。

- Rust の x86_64-pc-windows-msvc ツールチェーン
- Visual Studio または Build Tools の C++ ビルドツールと Windows SDK

```powershell
cargo build --release --locked --target x86_64-pc-windows-msvc
```

生成先は `target/x86_64-pc-windows-msvc/release/AnchorTodo.exe` です。

リリース用にサイズ優先の最適化、LTO、シンボルの削除を設定しています。Windows x64 の MSVC ターゲットには、ランタイムを静的リンクする設定も適用しています。

## PR の進め方

導入する順番は [開発ロードマップ](ROADMAP.md) にまとめています。全 46 本の PR を予定しており、1 本ずつビルドや動作を確認してからマージします。

細かいコミットを残すために、マージ方法は **Create a merge commit** を使います。v1.0.0 の基本機能から、v1.4.0 の表示順切り替えまで、段階的に整備していきます。
