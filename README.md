# 🌐 校园网自动登录

校园网自动登录工具，包含两个实现：

- **Windows PowerShell 版**：不需要 Python、不需要浏览器、不需要 Selenium，直接调用 Dr.COM / EPortal 登录接口。
- **Router Dr.COM 版**：适合 SSH 解锁后的路由器直接承担校园网登录，不依赖电脑开机。

> ⚠️ 本仓库只提交模板与通用脚本。真实账号、密码、HAR 抓包、日志、学校内网地址请勿提交。

## Windows PowerShell 版

### 特点

- 使用 Windows 自带 PowerShell。
- 双击 `login.bat` 即可运行。
- 不依赖 Python、Edge、EdgeDriver 或 Selenium。
- 先检测是否已联网，已联网则跳过。
- 离线时抓取 portal 页面参数，再调用 Dr.COM JSONP 登录接口。
- 密码不会写入日志。

### 创建配置文件

```bash
cp config.ini.example config.ini
```

编辑 `config.ini`：

```ini
[login]
url = http://PORTAL_HOST/a79.htm?wlanacname=Huawei
login_base = http://PORTAL_HOST:801/eportal/portal/login
username = 你的学号
password = 你的密码
isp = @cmcc
account_prefix = ,0,
```

`config.ini` 包含账号密码，已被 `.gitignore` 排除，不要提交。

### 运行

双击：

```text
login.bat
```

或命令行运行：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\login.ps1
```

日志写入：

```text
login.log
```

### Windows 开机自启动

可把 `login.bat` 的快捷方式放入：

```text
shell:startup
```

也可以使用任务计划程序，在用户登录时运行。

## Router Dr.COM 版

见 [`router/README.md`](router/README.md)。

核心思路：路由器每分钟检测是否联网；如果离线，使用 Dr.COM / EPortal 的 JSONP 登录接口提交认证；如果已联网，则跳过。

日志默认保存在：

```sh
/data/campus-login/campus-login.log
```

## 如何适配你的校园网

浏览器打开登录页，按 F12 → Network → Preserve log，手动登录一次，找到类似请求：

```text
/eportal/portal/login?callback=...&login_method=1&user_account=...&user_password=...
```

把观察到的值填入配置，尤其是：

- `url`
- `login_base`
- `isp`
- `account_prefix`

常见 Dr.COM 4.x 账号格式是：

```text
,0,学号@cmcc
```

也就是：

```ini
account_prefix = ,0,
isp = @cmcc
```

## 文件说明

```text
.
├── login.ps1                  # Windows PowerShell 主脚本
├── login.bat                  # Windows 双击入口
├── config.ini.example         # Windows 配置模板
├── requirements.txt           # 说明：不再需要 Python 依赖
├── router/
│   ├── README.md
│   ├── drcom-router-login.sh
│   ├── run-router-login.sh
│   └── router-config.example
└── README.md
```

## 安全提醒

- 不要提交 `config.ini`、`/data/campus-login/config`、HAR 抓包或日志。
- HAR / Copy as cURL 里通常包含账号密码，分享前必须脱敏。
- 脚本不主动记录密码，但日志会记录 portal 返回摘要和错误信息，公开日志前必须检查并脱敏。

## 分享给同学

- 推荐直接分享 GitHub 仓库链接或 GitHub 下载的源码 ZIP。不要把本地运行目录直接打包，其中可能包含真实配置和日志；`.gitignore` 只影响 Git，不会过滤手动打包的文件。
- 每位同学从配置模板创建自己的配置，填写本人账号密码。配置以明文保存在本机，不要共用账号或发送已填好的配置。
- 同一宿舍楼也可能使用不同运营商、认证入口或设备绑定。先手动登录确认账号可用，再核对 `url`、`login_base`、`isp` 和 `account_prefix`；脚本仅适用于相应的 Dr.COM / EPortal 接口。
- 优先使用 Windows 版试运行，成功后再配置自启动。路由器版需要设备具备相应的 shell、curl 和 cron 环境，复制 shell 脚本及配置时保留 LF 换行。
- 当前模板使用 HTTP，并通过 GET 请求提交认证参数。日志、抓包和错误信息可能包含个人信息或认证参数；求助时先脱敏，不要公开完整请求 URL，也不要在其他网站复用校园网密码。
- 使用本人获准使用的校园网账号，并遵守学校关于路由器、设备数和自动登录的规定。失败时先检查配置和日志，避免重复增加定时任务或高频重试。
- 项目采用 MIT 许可证，转发源码时保留 `LICENSE`。

## License

[MIT](LICENSE)
