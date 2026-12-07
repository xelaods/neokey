# NeoKey

Askに着想を得た暗いガラス調のiPhoneキーボード。非公式の試作です。

## ビルド

GitHub Actionsの **Build iOS keyboard** がプッシュ時にMac上でXcodeGenを実行し、署名前の `NeoKey-unsigned.ipa` をArtifactsに保存します。これはそのままiPhoneにインストールできる署名済みIPAではありません。自分の証明書と適切なプロビジョニングプロファイルで、アプリ本体と拡張を署名してください。

Macで直接入れる場合は、XcodeとXcodeGenを入れて、このフォルダで `xcodegen generate` を実行します。`NeoKey.xcodeproj` を開き、NeoKeyとNeoKeyKeyboardの両方のターゲットで同じTeamを選択して「Automatically manage signing」を有効にします。Bundle Identifierが既存アプリと重複する場合は `project.yml` の2つのIdentifierを変更して再生成します。iPhoneを選択してNeoKeyを実行してください。

インストール後は iPhoneの設定 → 一般 → キーボード → キーボード → 新しいキーボードを追加 → NeoKey。入力欄で地球儀を長押しして選択します。

## 試作の機能

- 日本語12キーのタップ・フリック、濁点・半濁点・小文字、かな候補と小さな内蔵漢字辞書。
- 英語QWERTY、Shift、数字・記号、削除、空白、英日切替、システムキーボードへの切替。
- キーの沈み込み・波紋・発光、候補のフェード、背景の遅い動き。iOSの「視差効果を減らす」を尊重。
- インターネット接続とキーボードのフルアクセスは不要。

漢字変換は内蔵辞書の語だけで、一般的な日本語IMEと同等ではありません。確定前の文字は候補欄に表示し、確定時に入力欄へ挿入します。パスワード欄と電話番号欄はiOSがシステムキーボードに切り替えます。実機操作はまだ未検証です。
