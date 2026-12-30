# 万亿输入法 · 高情商回复输入法

> 复制她的话，选一句有温度的回复，再发给她。

这是给你自己用的 iPhone 输入法项目。它不上架，既可以像普通键盘一样打字（26 键拼音 / 9 键拼音 / 英文 / 数字符号 / 表情），也可以切到高情商回复；高情商既保留本地规则，也可以开启 AI 模式（免费智谱 / 付费 DeepSeek）。开启 AI 后，聊天内容会发送给 AI 服务商来生成回复；关掉 AI 就回到本地规则，不联网。网页版仍然是本地规则，首次需要联网打开，之后可离线使用。

先说清楚苹果的限制，免得你走弯路：

- **苹果不允许直接下载一个没签名的输入法。** 真正的系统键盘必须先打包成 App，再用 Apple ID 签名安装。
- 免费 Apple ID 可以签名，但 **7 天后过期**，需要重新签名；苹果也限制免费账号同时最多 3 个自签 App。
- 因此这里给你两条路：
  1. **方案 A：网页版**（推荐先用）——免费、不用装签名、当天就能用；把它添加到主屏幕，复制她的话、粘贴、生成、复制回复。它**不是系统键盘**，但最好上手。
  2. **方案 B：真正的 iPhone 键盘**——我已经把 iOS 键盘工程写好；你需要按步骤用 GitHub 免费编译，再用 Sideloadly 免费签名安装。装好后可以在微信输入框里直接用「万亿输入法」。

如果你只想要一个能马上用的东西，先用方案 A。确认这套回复真的适合你，再折腾方案 B。

---

## 方案 A：网页版（最快、真正免费、无需电脑长期开机）

网页版源码在 `docs/`，已经是可安装到 iPhone 主屏幕的 PWA。首次需要联网打开，之后离线也能用。

### 1. 免费放到网上（二选一）

**方式一：GitHub Pages（和方案 B 共用同一个仓库）**

1. 在 GitHub 新建一个仓库，例如 `heart-keyboard`，选择 **Public**。
2. 把本项目里的所有文件上传上去。
3. 仓库 **Settings → Pages**：
   - Build and deployment → Source 选 **Deploy from a branch**
   - Branch 选 **main**，目录选 **/docs**，点 Save
4. 等 1–2 分钟，打开：
   `https://你的GitHub用户名.github.io/仓库名/`
5. 用 iPhone Safari 打开这个网址。

**方式二：Netlify Drop（不需要 GitHub Pages）**

1. 打开 <https://app.netlify.com/drop>。
2. 把项目里的 `docs` 文件夹拖进去。
3. 按提示登录，拿到一个 `https://xxx.netlify.app` 网址。
4. 用 iPhone Safari 打开。

> 如果 GitHub Pages 在国内打不开，试试 Netlify Drop 或 Cloudflare Pages。首次打开需要网络。

### 2. 添加到 iPhone 主屏幕

1. Safari 打开上面的网址。
2. 点底部中间的 **分享** 按钮。
3. 点 **添加到主屏幕** → 添加。
4. 以后从主屏幕的「万亿」图标打开。

### 3. 用法

1. 在微信/QQ 里长按她的话 → **复制**。
2. 打开「万亿输入法」，点输入框右上角 **粘贴**（首次会弹出「允许粘贴」，点允许）。
3. 选 **暧昧 / 恋爱 / 朋友 / 哄人**，点 **生成高情商回复**。
   - 下面还能选场景（撒娇/道歉/约见面/拒绝/和好）、长度（短句/标准/三连发）、风格（克制/自然/直球）、候选数量（3/6条）、她的性格和表情。
   - 如果选了三连发，每条短消息会有单独的复制按钮，逐条发。
4. 三条回复里挑一句，点右上角 **复制**。
5. 回聊天框长按 → 粘贴 → 发送。
6. 不满意就点 **换一批**。

网页版和系统键盘使用同一套回复引擎，回复内容是一样的。

---

## 方案 B：真正的 iPhone 键盘（免费 Apple ID + 7 天续签）

### 它是怎么工作的

- 你在微信复制她的话；
- 长按地球图标切换到「万亿输入法」；
- 点键盘右上角 **读取**，它会读取剪贴板里的文字；
- 选语气，点 **填入输入框**，回复就会出现在聊天框里；
- 你确认后点键盘右侧的 **发送**（模拟回车键）；微信输入框的回车如果是发送，就会发出去。

本地模式不联网，也不会上传聊天内容；开启 AI 模式后，内容会发给 AI 服务商生成回复。发送键只是模拟回车，不同 App 对回车键的定义不同，微信里通常可以，其他 App 可能只是换行。

### 第 1 步：把项目放到 GitHub

1. 打开 <https://github.com> 登录。
2. 右上角 **+ → New repository**。
3. 名字随便，例如 `heart-keyboard`，选 **Public**，Create repository。
4. 把本项目里的 `docs`、`ios`、`scripts`、`README.md` 上传到仓库（用 GitHub Desktop 或 Git 时，`.github` 也会一起上传）。
   - 注意：`.github` 是隐藏文件夹，GitHub 网页拖拽上传有时会跳过它。
   - 上传后确认仓库里有 `.github/workflows/build-ipa.yml`。没有的话，在 GitHub 点 **Add file → Create new file**，文件名填 `.github/workflows/build-ipa.yml`，把本地这个文件的内容粘进去，Commit。
   - 用 Git 命令上传更稳：
     ```bash
     git init
     git add .
     git commit -m "first"
     git branch -M main
     git remote add origin https://github.com/你的用户名/heart-keyboard.git
     git push -u origin main
     ```
     如果你的本地仓库已存在，略过 `git init` 那几行。
     不熟悉 Git 的话，用 **GitHub Desktop** 添加这个文件夹并 Publish repository 也可以，它会带上隐藏的 `.github` 文件夹。

### 第 2 步：让 GitHub 免费编译 IPA

1. 打开仓库的 **Actions** 标签页。
2. 左边选 **Build unsigned iPhone IPA**。
3. 点 **Run workflow → Run workflow**。
4. 等几分钟，出现绿色勾。
5. 点进这次运行，页面底部 **Artifacts** 下载 `HeartKeyboard-unsigned-ipa`。
6. 解压下载的 zip，里面是 `HeartKeyboard-unsigned.ipa`。
7. 这个 IPA 是**未签名**的，下一步用 Sideloadly 签名安装。

### 第 3 步：Windows 上用 Sideloadly 免费签名安装

需要准备：

- Windows 电脑；
- 一根能传数据的 iPhone 数据线；
- iPhone 上已经登录一个免费 Apple ID；
- 安装 [Sideloadly](https://sideloadly.io)；Windows 还需要苹果官网的 **iTunes 和 iCloud 网站下载版**（不要用 Microsoft Store 版；Sideloadly 官网有下载入口）。

步骤：

1. 电脑安装 Sideloadly；iPhone 连接电脑，在手机上点 **信任**，输入锁屏密码。
2. 打开 Sideloadly，把 `HeartKeyboard-unsigned.ipa` 拖进去。
3. **Apple account** 填你的免费 Apple ID；如果弹出双重认证，按提示输入验证码。
4. 点 **Start**，等待签名、安装完成。
   - 如果 Sideloadly 界面里有 **Remove Extensions / 移除扩展** 之类的选项，**不要勾选**；键盘本体就在扩展里。
   - 新版 Sideloadly 自带后台自动续签，可在软件设置里开启；免费账号的 7 天有效期仍然是苹果的限制，电脑关机时不能保证续签。
5. 第一次安装可能会提示需要打开 **开发者模式**：
   - iPhone **设置 → 隐私与安全性 → 开发者模式**，打开，重启，确认。
   - 如果找不到这个开关，先让 Sideloadly 再安装一次，再回来设置里找。
6. 信任开发者：
   - iPhone **设置 → 通用 → VPN与设备管理 → 你的 Apple ID → 信任**。
7. 如果安装后图标是灰的或点不开，通常是没有信任开发者，或证书过期。

> 免费 Apple ID 同时最多保留 **3 个自签 App**，每 7 天最多申请 10 个 App ID。这个键盘由「主 App + 键盘扩展」两部分组成，会占用 2 个 App ID。如果 Sideloadly 报 `No available App IDs`，换一个免费 Apple ID，或者等 7 天后再试。

### 第 4 步：在 iPhone 上开启键盘

1. **设置 → 通用 → 键盘 → 键盘 → 添加新键盘**。
2. 找到 **万亿输入法**，添加。
3. 在键盘列表点进 **万亿输入法**，打开 **允许完全访问**。
   - 苹果会弹出警告，这是所有第三方键盘都需要确认的步骤。
   - 这个项目里没有任何联网代码；允许完全访问只是为了能读取你刚复制的文字。
4. 如果 iOS 弹出「从其他 App 粘贴」权限：
- **设置 → 万亿输入法 → 从其他 App 粘贴 → 允许**；
- 或 iOS 17 及更新版本的路径：**设置 → App → 万亿输入法 → 从其他 App 粘贴 → 允许**。

### 第 5 步：实际使用

1. 在微信里长按她的话 → 复制。
2. 在聊天输入框里长按左下角的 **地球图标**，选择 **万亿输入法**。
3. 点键盘右上角 **读取**。
4. 选语气（暧昧 / 恋爱 / 朋友 / 哄人）。
5. 点键盘底部的 **← →** 切换候选回复。
6. 满意的话点 **填入输入框**，文字会进入聊天框。
7. 键盘右侧竖排有 **退格** 和 **发送**：退格可以删聊天框里的字，长按会连续删；点发送相当于按回车，微信里通常直接发出去。
8. 你可以再改几个字，确认后自己发送；发送键不能保证所有 App 都支持，微信里是按回车发送的逻辑。
9. 换一批：点底部 **换一批**。
10. 键盘右上角的向下箭头可以收起键盘；地球图标可以切回系统键盘。
11. 键盘右上角的齿轮是「更多设置」：可以选场景、长度（短句/标准/三连发）、风格（克制/自然/直球）、候选数量（3条/6条）、她的性格（默认/敏感细腻/理性慢热/活泼直率/直来直往/独立有主见/爱撒娇/嘴硬心软）、少量表情和 AI 回复。
    - 选 6 条时，卡片右上角会出现「全部」按钮，点开是 6 条候选清单，可以直接选一条。
    - 三连发时，点「填入第1条」填入第一条，自己发送后再点「填入第2条」；填完会变成「已填完」。
    - 设置一次后会记住；最近用过的句子会自动避开。
    - AI 回复默认开启，需要联网。齿轮里的 **「修改Key」** 菜单可以设置/更换 Key：  
      - **DeepSeek 付费**：到 `platform.deepseek.com` 充值并创建 API Key，复制后在菜单里选「粘贴 DeepSeek 付费 Key」。设置后优先使用 `deepseek-flash`，显示为 `AI付费`。
      - **智谱免费**：到 `open.bigmodel.cn` 创建免费 API Key，在菜单里选「粘贴 智谱 免费 Key」。没有付费 Key 时使用；免费模型忙时可能较慢，显示为 `AI免费`。
      - 两者都失败时会再试免费备用接口（`AI备用`），最后才回退本地规则。不填 Key 时也走免费备用接口。
    - 读取 AI 时会显示转圈提示；6 条候选会比 3 条慢一些。
    - 关掉 AI 回复就完全使用本地规则，不联网。AI 模式下她的话会发给对应 AI 服务商来生成回复。

> 第一次读取如果弹出粘贴确认，请点允许。密码、支付、银行卡等输入框会被 iOS 强制切回系统键盘，这是苹果对所有第三方键盘的限制；这些输入框里不能用万亿输入法。自定义键盘也不能使用系统听写麦克风。

### 打字模式

键盘最上方有 **「打字 / 高情商」** 切换，默认是「打字」。高情商页就是上面的回复界面；打字页是普通键盘。

- 顶部输入方式条：**26键 / 9键 / 英 / 123 / 😀**。
- **26键拼音**：输入拼音后在上方候选条选字；空格或「分词」选第一个候选，左右箭头翻页；退格先删拼音，再删输入框文字。
- **9键拼音**：用 2-9 输入拼音数字，候选条选词；「，」「。」直接插入标点，空格键选首/空格。
- **英文**：QWERTY 字母键盘；⇧ 大写一次。
- **123**：数字和常用符号。
- **😀**：24 个常用表情。
- 拼音完全离线，由 MIT 许可的 `@startsi/pinyin-core` 词库驱动；不需要系统拼音，也不会联网。候选效果可能不如专业输入法；手写、语音和完整 emoji 面板没有加入。
- 在打字页点「高情商」会切回回复面板；当前打字内容不会丢。顶部切换会记住上次选择。

### 第 6 步：7 天后续签

免费 Apple ID 签名的 App **7 天后会失效**。

- 到期后重新打开 Sideloadly，用**同一个 Apple ID**，再拖入同一个 IPA，点 Start。
- 如果 Sideloadly 的自动刷新守护进程在运行，它会在过期前自动重签；没有开启自动刷新时再手动重装。
- 不需要先卸载；覆盖安装即可，设置通常还在。
- 如果键盘列表里的「万亿输入法」消失了，重新安装后再去键盘设置里确认一次。
- 想少连电脑，可以了解 [SideStore](https://sidestore.io) 或 [AltStore](https://altstore.io)，它们可以在手机上定期刷新签名，但初次安装流程比 Sideloadly 复杂，需要先装电脑端和一个 VPN 描述文件。先用 Sideloadly 把键盘跑起来更简单。

### 常见报错

| 现象 | 处理 |
| --- | --- |
| GitHub Actions 没有工作流 | 确认仓库根目录存在 `.github/workflows/build-ipa.yml`，且分支是 `main`。 |
| Actions 里找不到 Artifact | 等构建完全结束；Artifact 在运行记录页面最下面。 |
| Sideloadly 报签名失败 | 更新 Sideloadly、iTunes/Apple 设备驱动，确认 Apple ID 能正常登录；有些网络环境需要稳定连接 Apple 服务器。 |
| 报 `No available App IDs` | 免费账号 App ID 用完了；换一个 Apple ID，或等 7 天。 |
| 安装后无法打开 | 设置 → 通用 → VPN与设备管理，信任你的 Apple ID；检查开发者模式。 |
| 键盘列表里找不到 | 先打开一次主 App，再去键盘设置；重启聊天 App 或手机。 |
| 点「读取」没反应 | 确认已复制文字；确认打开「允许完全访问」；确认「从其他 App 粘贴」已允许；换一段文字再试。 |
| 填入时插到了旧文字中间 | 发送前先把聊天输入框清空，再点「填入输入框」。 |

---

## 有 Mac 时直接编译

如果你有 Mac，可以跳过 GitHub Actions：

```bash
brew install xcodegen
cd ios
xcodegen generate
open HeartKeyboard.xcodeproj
```

在 Xcode 里选择 `HeartKeyboard` 工程，在 Signing & Capabilities 里勾选 **Automatically manage signing**，Team 选你自己的免费 Apple ID，连接 iPhone 运行。免费账号同样 7 天过期。

---

## 回复引擎和内容

- 场景：34 类，包括疲惫、难过、生气、焦虑、生病、失眠、工作受挫、自我怀疑、冷战、分手危机、道歉、开心、想你、表白、夸你、感谢、关心你、穿搭、无聊、吃饭、天气、晚安、答应/确认等。
- 可手动选择场景：撒娇 / 道歉 / 约见面 / 拒绝 / 冷战和好 / 舔狗（彩虹屁），也可以让系统自动识别。
- 语气：暧昧 / 恋爱 / 朋友 / 哄人。
- 长度：短句 / 标准 / 三连发（一条回复拆成多条短消息）；风格：克制 / 自然 / 直球。
- 她的性格：默认 / 敏感细腻 / 理性慢热 / 活泼直率 / 直来直往 / 独立有主见 / 爱撒娇 / 嘴硬心软；可以选择是否带少量表情。
- 每次给 3 条或 6 条，覆盖 **接住情绪、升温、具体行动** 三种策略；点「换一批」可以换一组。
- 候选数量可选 3 条或 6 条；6 条时可以点「全部」直接看完整候选清单。
- 记住最近用过的句子，下一次生成时自动避开。
- 本地规则模式：全部在本地由 `docs/engine.js` 生成，不需要 AI API，不花钱，不上传消息。

### AI 模式

- 键盘齿轮里有「AI 回复」开关，默认开启。开启后，会把对方的话、关系阶段、场景、长度、风格、性格和最近用过的句子发给 AI，生成 3 条或 6 条候选。
- 齿轮里的 **「修改Key」** 可以设置 DeepSeek 付费 Key 和智谱免费 Key。设置了 DeepSeek Key 时优先用付费的 `deepseek-flash`，成功时显示 `AI付费 · ...`。
- 付费不可用或未设置付费 Key 时，按顺序尝试智谱 **GLM-4.7-Flash**、**GLM-4.6V-Flash**，再试 Pollinations 免费备用接口，显示 `AI免费 · ...` / `AI备用 · ...`；都失败才回退本地规则。
- 如果最终回退本地，卡片顶部会显示 `AI连不上：...` 和具体错误码，方便定位是 Key、限流还是网络问题。
- 两把 Key 都只保存在键盘本机设置中，不会写进仓库；关闭 AI 后完全回到本地规则，不联网。
- 免费 AI 接口可能限流、排队或暂时不可用；DeepSeek 付费接口也可能受网络或账号余额影响。失败时会自动回退。

本地规则模式不是大模型，不会真正理解每句话的微妙含义。它是按关键词和场景匹配的「本地话术库 + 组合逻辑」。所以：

- 发之前最好自己改一两个字，让它更像你说话；
- 遇到不常见的场景，可能会走通用回复；这时请开启 AI 回复；
- 不要机械照搬，更不要用它去操控别人。高情商的核心是认真听、尊重对方的感受。

### 修改回复内容

1. 编辑 `docs/engine.js` 里的场景或模板。
2. 在项目根目录运行：
   ```bash
   node scripts/verify-engine.cjs
   ```
   确认 816 组生成没有结构问题。
3. 把 `docs/engine.js` 同步到键盘扩展：
   - Windows：`powershell -ExecutionPolicy Bypass -File scripts/sync-engine.ps1`
   - Mac/Linux：`bash scripts/sync-engine.sh`
4. 重新上传 GitHub，Actions 会自动重新编译 IPA。

---

## 项目结构

```
heart-keyboard/
├─ docs/                        网页版 / PWA（GitHub Pages 用这个目录）
│  ├─ index.html
│  ├─ styles.css
│  ├─ app.js
│  ├─ engine.js                 ← 回复引擎（网页和键盘共用同一份）
│  ├─ manifest.webmanifest
│  ├─ sw.js
│  └─ icons/
├─ ios/
│  ├─ project.yml               XcodeGen 工程定义
│  ├─ App/                      SwiftUI 主 App（开启指引、隐私说明）
│  ├─ Keyboard/                 UIKit 键盘扩展
│  ├─ Shared/ReplyEngine.swift  用 JavaScriptCore 加载 engine.js
│  ├─ Keyboard/TypingKeyboardView.swift  打字键位、候选条、表情面板
│  ├─ Keyboard/PinyinBridge.swift        用 JavaScriptCore 跑离线拼音
│  └─ Resources/
│     ├─ engine.js              从 docs/engine.js 复制过来
│     ├─ pinyin.js              @startsi/pinyin-core 打包的离线拼音引擎
│     └─ pinyin-core-LICENSE.txt
├─ .github/workflows/build-ipa.yml   GitHub Actions 生成未签名 IPA
├─ scripts/
│  ├─ verify-engine.cjs
│  ├─ sync-engine.ps1
│  └─ sync-engine.sh
└─ README.md
```

### 隐私说明

- 网页版：不发起任何业务网络请求；只把 `engine.js` 等静态文件放到你自己的托管地址。回复不写入服务器，输入内容也不保存。
- iOS 键盘：没有分析 SDK、没有 App Group。打字的拼音和本地回复都在本机；只有你开启 AI 回复并设置 Key 时，才会通过 `URLSession` 把聊天内容发给 AI 服务商。设置里的「允许完全访问」用于读取剪贴板和联网 AI。
- 剪贴板只在点「读取」时读，不在后台自动读。

### 已验证 / 未验证

- 已验证：回复引擎 816 组生成、26 个意图识别用例，以及场景/长度/风格/性格/表情/候选数量/防重复选项；网页版在 Chromium 移动视口下测试了自动生成、切换语气和场景（含舔狗）、三连发、切换性格、表情、6 条候选、换一批、清空、示例、离线重载和深色模式，没有控制台错误；离线拼音引擎也在 Node 里用 26 键和 9 键各跑了一组真实候选。
- 待验证：iOS 工程需要在 Mac 或 GitHub Actions 上编译；当前这台 Windows 电脑无法编译 iOS 代码。打字模式、9 键、表情和顶部切换还需要装到 iPhone 上实测。如果 Actions 构建报错或真机有异常，把日志/现象发给我，我继续改。

---

## 许可

仅限你自己个人使用。不要上架、转卖或用来冒充真人情感关系。回复内容请自己把关。

拼音引擎使用 MIT 许可的 [`@startsi/pinyin-core`](https://github.com/kililixi/pinyin-ime)，许可证保存在 `ios/Resources/pinyin-core-LICENSE.txt`。
