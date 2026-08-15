# SPCNYY Windows 全自动编译脚本
# 保存为 build_spcnyy.ps1，右键"使用PowerShell运行"

Write-Host ""
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "  SPCNYY Windows 全自动编译" -ForegroundColor Yellow
Write-Host "  自动安装Python / 生成源码 / 打包EXE" -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host ""

# ============================================================
# 1. 检测并自动安装 Python
# ============================================================
Write-Host "[1/7] 检测 Python 环境..." -ForegroundColor Yellow

$pythonInstalled = $false
try {
    $pyVer = python --version 2>&1
    if ($pyVer -match "Python 3\.") {
        $pythonInstalled = $true
        Write-Host "  ✅ 已安装: $pyVer" -ForegroundColor Green
    }
} catch {}

if (-not $pythonInstalled) {
    Write-Host "  ⚠️  未找到 Python，正在自动下载安装..." -ForegroundColor Yellow
    Write-Host "  这可能需要几分钟，请勿关闭窗口..." -ForegroundColor Gray
    
    # 下载 Python 3.12 官方安装包
    $pythonUrl = "https://www.python.org/ftp/python/3.12.4/python-3.12.4-amd64.exe"
    $pythonInstaller = "$env:TEMP\python_installer.exe"
    
    Write-Host "  正在下载 Python 3.12.4..." -ForegroundColor Gray
    Invoke-WebRequest -Uri $pythonUrl -OutFile $pythonInstaller -UseBasicParsing
    
    Write-Host "  正在安装 Python (静默安装)..." -ForegroundColor Gray
    Start-Process -FilePath $pythonInstaller -ArgumentList "/quiet InstallAllUsers=1 PrependPath=1 Include_test=0" -Wait
    
    # 刷新环境变量
    $env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
    
    Write-Host "  ✅ Python 安装完成" -ForegroundColor Green
}

# ============================================================
# 2. 创建桌面项目目录
# ============================================================
Write-Host "[2/7] 创建项目目录..." -ForegroundColor Yellow

$PROJECT_DIR = "$env:USERPROFILE\Desktop\SPCNYY"
if (Test-Path $PROJECT_DIR) {
    Remove-Item -Recurse -Force $PROJECT_DIR
}
New-Item -ItemType Directory -Path $PROJECT_DIR -Force | Out-Null
Set-Location $PROJECT_DIR
Write-Host "  ✅ 目录创建完成: $PROJECT_DIR" -ForegroundColor Green

# ============================================================
# 3. 安装 Python 依赖
# ============================================================
Write-Host "[3/7] 安装依赖..." -ForegroundColor Yellow
python -m pip install --upgrade pip > $null 2>&1
python -m pip install pyinstaller requests > $null 2>&1
Write-Host "  ✅ 完成" -ForegroundColor Green

# ============================================================
# 4. 生成源文件
# ============================================================
Write-Host "[4/7] 生成源文件..." -ForegroundColor Yellow

# main.py
@"
import tkinter as tk
import sys
import os
if getattr(sys, 'frozen', False):
    BASE_DIR = os.path.dirname(sys.executable)
else:
    BASE_DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, BASE_DIR)
from launcher import Launcher
if __name__ == "__main__":
    root = tk.Tk()
    root.withdraw()
    launcher = Launcher(root)
    launcher.run()
    root.mainloop()
"@ | Out-File -FilePath "main.py" -Encoding utf8

# launcher.py
@"
import tkinter as tk
from tkinter import ttk
import time
import sys
import os
if getattr(sys, 'frozen', False):
    BASE_DIR = os.path.dirname(sys.executable)
else:
    BASE_DIR = os.path.dirname(os.path.abspath(__file__))
class Launcher:
    def __init__(self, root):
        self.root = root
        self.window = tk.Toplevel(root)
        self.window.overrideredirect(True)
        self.window.geometry("400x280")
        self.window.configure(bg="#1C1C1E")
        self.window.update_idletasks()
        x = (self.window.winfo_screenwidth() - 400) // 2
        y = (self.window.winfo_screenheight() - 280) // 2
        self.window.geometry(f"+{x}+{y}")
        logo = tk.Label(self.window, text="SPCNYY", font=("Helvetica", 36, "bold"),
                        fg="#D4AF37", bg="#1C1C1E")
        logo.pack(pady=30)
        sub = tk.Label(self.window, text="中文编程翻译层", font=("Helvetica", 11),
                       fg="#888888", bg="#1C1C1E")
        sub.pack()
        self.progress = ttk.Progressbar(self.window, length=280, mode='determinate')
        self.progress.pack(pady=20)
        self.status = tk.Label(self.window, text="加载引擎...", font=("Helvetica", 9),
                               fg="#888888", bg="#1C1C1E")
        self.status.pack()
        self.window.after(100, self._load)
    def run(self):
        pass
    def _load(self):
        steps = [(25, "加载映射表..."), (50, "加载习惯表..."), (75, "初始化编辑器..."), (100, "准备就绪...")]
        for v, t in steps:
            self.progress['value'] = v
            self.status.config(text=t)
            self.window.update()
            time.sleep(0.15)
        self.window.after(200, self._fade_out)
    def _fade_out(self):
        alpha = 1.0
        while alpha > 0:
            alpha -= 0.05
            self.window.attributes('-alpha', alpha)
            self.window.update()
            time.sleep(0.015)
        self.window.destroy()
        from login import LoginWindow
        LoginWindow(self.root)
"@ | Out-File -FilePath "launcher.py" -Encoding utf8

# login.py
@"
import tkinter as tk
from tkinter import messagebox
import json
import os
import sys
import webbrowser
import threading
if getattr(sys, 'frozen', False):
    BASE_DIR = os.path.dirname(sys.executable)
else:
    BASE_DIR = os.path.dirname(os.path.abspath(__file__))
try:
    from recharge import show_recharge_window, get_balance
except:
    def show_recharge_window(parent): pass
    def get_balance(api_key): return "未知"
class LoginWindow:
    def __init__(self, root):
        self.root = root
        self.window = tk.Toplevel(root)
        self.window.title("SPCNYY 登录")
        self.window.geometry("480x420")
        self.window.configure(bg="#1C1C1E")
        self.window.resizable(False, False)
        self.window.update_idletasks()
        x = (self.window.winfo_screenwidth() - 480) // 2
        y = (self.window.winfo_screenheight() - 420) // 2
        self.window.geometry(f"+{x}+{y}")
        tk.Label(self.window, text="SPCNYY", font=("Helvetica", 28, "bold"),
                 fg="#D4AF37", bg="#1C1C1E").pack(pady=15)
        frame = tk.Frame(self.window, bg="#1C1C1E")
        frame.pack(pady=10, padx=30, fill=tk.X)
        tk.Label(frame, text="DeepSeek API Key", fg="#F5F5F7", bg="#1C1C1E",
                 font=("Helvetica", 10)).grid(row=0, column=0, sticky="w", pady=3)
        self.api_key = tk.Entry(frame, width=40, bg="#2C2C2E", fg="#F5F5F7",
                                insertbackground="#F5F5F7", font=("Helvetica", 10))
        self.api_key.grid(row=1, column=0, pady=(0, 8))
        self.balance_label = tk.Label(frame, text="💰 余额: 点击查询", fg="#888888",
                                      bg="#1C1C1E", font=("Helvetica", 9))
        self.balance_label.grid(row=2, column=0, sticky="w", pady=2)
        tk.Label(frame, text="用户标识", fg="#F5F5F7", bg="#1C1C1E",
                 font=("Helvetica", 10)).grid(row=3, column=0, sticky="w", pady=3)
        self.user_id = tk.Entry(frame, width=40, bg="#2C2C2E", fg="#F5F5F7",
                                insertbackground="#F5F5F7", font=("Helvetica", 10))
        self.user_id.grid(row=4, column=0, pady=(0, 8))
        self.user_id.insert(0, "default_user")
        self.remember = tk.IntVar(value=1)
        tk.Checkbutton(frame, text="记住API Key", variable=self.remember,
                       fg="#F5F5F7", bg="#1C1C1E", selectcolor="#1C1C1E",
                       font=("Helvetica", 9)).grid(row=5, column=0, sticky="w")
        btn_frame = tk.Frame(self.window, bg="#1C1C1E")
        btn_frame.pack(pady=12)
        tk.Button(btn_frame, text="在线进入", command=self.login_online,
                  bg="#D4AF37", fg="#1C1C1E", width=12, font=("Helvetica", 10, "bold")).pack(side=tk.LEFT, padx=5)
        tk.Button(btn_frame, text="离线进入", command=self.login_offline,
                  bg="#2C2C2E", fg="#F5F5F7", width=12, font=("Helvetica", 10)).pack(side=tk.LEFT, padx=5)
        tk.Button(self.window, text="💳 充值", command=self.open_recharge,
                  bg="#2C2C2E", fg="#F5F5F7", font=("Helvetica", 9)).pack(pady=5)
        tk.Button(self.window, text="🔄 查询余额", command=self.check_balance,
                  bg="#2C2C2E", fg="#F5F5F7", font=("Helvetica", 9)).pack()
        self._load_saved()
        self.root.deiconify()
    def _load_saved(self):
        p = os.path.join(BASE_DIR, "习惯文件夹/用户设置.json")
        if os.path.exists(p):
            try:
                with open(p, 'r') as f:
                    c = json.load(f)
                    if c.get("remember_api_key") and c.get("api_key"):
                        self.api_key.insert(0, c["api_key"])
                        self.remember.set(1)
                    if c.get("user_id"):
                        self.user_id.delete(0, tk.END)
                        self.user_id.insert(0, c["user_id"])
            except: pass
    def _save_config(self, api_key, user_id):
        p = os.path.join(BASE_DIR, "习惯文件夹")
        os.makedirs(p, exist_ok=True)
        with open(os.path.join(p, "用户设置.json"), 'w') as f:
            json.dump({"api_key": api_key if self.remember.get() else "", "user_id": user_id, "remember_api_key": bool(self.remember.get())}, f)
    def check_balance(self):
        key = self.api_key.get().strip()
        if not key:
            messagebox.showwarning("提示", "请先输入API Key")
            return
        self.balance_label.config(text="💰 查询中...")
        threading.Thread(target=self._do_check_balance, args=(key,), daemon=True).start()
    def _do_check_balance(self, key):
        try:
            bal = get_balance(key)
            self.window.after(0, lambda: self.balance_label.config(text=f"💰 余额: {bal}"))
        except:
            self.window.after(0, lambda: self.balance_label.config(text="💰 余额: 查询失败"))
    def open_recharge(self):
        try:
            show_recharge_window(self.window)
        except:
            webbrowser.open("https://platform.deepseek.com/api_keys")
    def login_online(self):
        key = self.api_key.get().strip()
        uid = self.user_id.get().strip() or "default_user"
        if not key:
            messagebox.showwarning("提示", "请输入API Key")
            return
        self._save_config(key, uid)
        self.window.destroy()
        from editor import EditorWindow
        EditorWindow(self.root, key, uid, True)
    def login_offline(self):
        uid = self.user_id.get().strip() or "default_user"
        self._save_config("", uid)
        self.window.destroy()
        from editor import EditorWindow
        EditorWindow(self.root, "", uid, False)
"@ | Out-File -FilePath "login.py" -Encoding utf8

# recharge.py
@"
import tkinter as tk
import webbrowser
import requests
def get_balance(api_key):
    try:
        headers = {"Authorization": f"Bearer {api_key}"}
        resp = requests.get("https://api.deepseek.com/v1/balance", headers=headers, timeout=10)
        if resp.status_code == 200:
            data = resp.json()
            return f"${data.get('total', 0):.2f}"
        return "查询失败"
    except:
        return "网络错误"
def show_recharge_window(parent):
    win = tk.Toplevel(parent)
    win.title("充值")
    win.geometry("350x200")
    win.configure(bg="#1C1C1E")
    win.resizable(False, False)
    tk.Label(win, text="DeepSeek 充值", font=("Helvetica", 16, "bold"),
             fg="#D4AF37", bg="#1C1C1E").pack(pady=20)
    tk.Label(win, text="点击下方按钮跳转充值页面", fg="#888888", bg="#1C1C1E").pack()
    tk.Button(win, text="打开充值页面", command=lambda: webbrowser.open("https://platform.deepseek.com/api_keys"),
              bg="#D4AF37", fg="#1C1C1E", width=20).pack(pady=15)
    tk.Button(win, text="关闭", command=win.destroy, bg="#2C2C2E", fg="#F5F5F7", width=20).pack()
"@ | Out-File -FilePath "recharge.py" -Encoding utf8

# ai.py
@"
import requests
import json
class AIAssistant:
    def __init__(self, api_key, mapping, lang_mappings):
        self.api_key = api_key
        self.base_url = "https://api.deepseek.com/v1"
        self.mapping = mapping
        self.lang_mappings = lang_mappings
    def ask(self, question):
        headers = {"Authorization": f"Bearer {self.api_key}", "Content-Type": "application/json"}
        data = {"model": "deepseek-chat", "messages": [{"role": "user", "content": question}], "stream": False, "max_tokens": 4096}
        try:
            r = requests.post(f"{self.base_url}/chat/completions", headers=headers, json=data, timeout=60)
            if r.status_code == 200:
                return r.json()["choices"][0]["message"]["content"]
            return f"API错误: {r.status_code}"
        except Exception as e:
            return f"错误: {str(e)}"
    def debug(self, code):
        mapping_str = "SPCNYY 中文 -> 英文 映射表：\n"
        for cn, en in self.mapping.items():
            mapping_str += f"  {cn} -> {en}\n"
        prompt = f"""你是SPCNYY编程助手。用户用中文写代码，目标语言是 Python。

映射表：
{mapping_str}

用户代码：
{code}

规则：
1. 只检查能否在 Python 中运行
2. 忽略代码规范
3. 中文标点自动转英文，不要报错
4. 如果代码能运行，直接说"代码可以运行"
5. 如果有错，指出错误行并给出修正后的完整代码
6. 用中文回答，简洁"""
        return self.ask(prompt)
"@ | Out-File -FilePath "ai.py" -Encoding utf8

# language.py
@"
import re
MAPPING = {
    "如果": "if", "否则": "else", "否则如果": "elif",
    "循环": "for", "当": "while", "遍历": "for",
    "定义": "def", "返回": "return", "打印": "print",
    "输入": "input", "导入": "import", "类": "class",
    "ruguo": "if", "fouze": "else", "xunhuan": "for",
    "dang": "while", "dingyi": "def", "fanhui": "return",
    "dayin": "print", "shuru": "input", "daoru": "import", "lei": "class",
    "（": "(", "）": ")", "【": "[", "】": "]",
    "｛": "{", "｝": "}", "“": '"', "”": '"',
    "‘": "'", "’": "'", "：": ":", "；": ";", "，": ",",
}
def translate(content):
    result = content
    for cn, en in sorted(MAPPING.items(), key=lambda x: len(x[0]), reverse=True):
        result = result.replace(cn, en)
    result = re.sub(r'for\s+(\d+)\s+次\s*:', r'for i in range(\1):', result)
    result = re.sub(r'for\s+([a-zA-Z_]\w*)\s+次\s*:', r'for i in range(\1):', result)
    result = re.sub(r'for\s+(\d+)\s*:', r'for i in range(\1):', result)
    result = re.sub(r'for\s+([a-zA-Z_]\w*)\s*:', r'for i in range(\1):', result)
    result = re.sub(r'while\s+(.+?)\s*:', r'while \1:', result)
    return result
"@ | Out-File -FilePath "language.py" -Encoding utf8

# editor.py
@"
import tkinter as tk
from tkinter import ttk, filedialog, messagebox, scrolledtext
import os
import json
import re
import sys
import threading
if getattr(sys, 'frozen', False):
    BASE_DIR = os.path.dirname(sys.executable)
else:
    BASE_DIR = os.path.dirname(os.path.abspath(__file__))

class EditorWindow:
    def __init__(self, root, api_key, user_id, online):
        self.root = root
        self.api_key = api_key
        self.user_id = user_id
        self.online = online
        self.current_file = None
        self.ai = None
        self.learn_window = None
        self.window = tk.Toplevel(root)
        self.window.title("SPCNYY - 未命名.spc")
        self.window.geometry("1200x750")
        self.window.configure(bg="#0D0D0D")
        self.window.minsize(900, 500)
        self._create_menu()
        self._create_toolbar()
        self._create_layout()
        self._load_words()
        self._load_mappings()
        self.text.bind('<Tab>', self._on_tab)
        self.text.bind('<Control-s>', self._on_save)
        self.text.bind('<Control-o>', self._on_open)
        self.text.bind('<Control-n>', self._new_file)
        self.text.bind('<Control-r>', self._run_code)
        self.text.bind('<KeyRelease>', self._on_key)
        self.text.bind('<ButtonRelease>', self._on_key)
        self._update_status()
        self._setup_ai()
        self._new_file()
        self.window.protocol("WM_DELETE_WINDOW", self._on_close)

    def _create_menu(self):
        mb = tk.Menu(self.window, bg="#1C1C1E", fg="#F5F5F7")
        fm = tk.Menu(mb, tearoff=0, bg="#1C1C1E", fg="#F5F5F7")
        fm.add_command(label="新建", command=self._new_file)
        fm.add_command(label="打开", command=self._on_open)
        fm.add_command(label="保存", command=self._on_save)
        fm.add_separator()
        fm.add_command(label="导出源码", command=self._export)
        fm.add_separator()
        fm.add_command(label="退出", command=self._on_close)
        mb.add_cascade(label="文件", menu=fm)
        rm = tk.Menu(mb, tearoff=0, bg="#1C1C1E", fg="#F5F5F7")
        rm.add_command(label="运行", command=self._run_code)
        rm.add_command(label="AI纠错", command=self._ai_debug)
        mb.add_cascade(label="运行", menu=rm)
        sm = tk.Menu(mb, tearoff=0, bg="#1C1C1E", fg="#F5F5F7")
        sm.add_command(label="充值", command=self._open_recharge)
        sm.add_command(label="查询余额", command=self._check_balance)
        sm.add_command(label="📘 学习搭子", command=self._open_learn_window)
        mb.add_cascade(label="设置", menu=sm)
        self.window.config(menu=mb)

    def _create_toolbar(self):
        tb = tk.Frame(self.window, bg="#1C1C1E", height=35)
        tb.pack(fill=tk.X)
        tb.pack_propagate(False)
        for t,c in [("新建",self._new_file),("打开",self._on_open),("保存",self._on_save),("运行",self._run_code)]:
            tk.Button(tb, text=t, command=c, bg="#2C2C2E", fg="#F5F5F7", font=("Helvetica",9), padx=8).pack(side=tk.LEFT, padx=2)
        tk.Button(tb, text="📘 搭子", command=self._open_learn_window,
                  bg="#D4AF37", fg="#1C1C1E", font=("Helvetica",9,"bold"), padx=8).pack(side=tk.LEFT, padx=10)
        mode_label = tk.Label(tb, text="🟢 在线" if self.online else "⚪ 离线",
                              fg="#28C840" if self.online else "#888888", bg="#1C1C1E")
        mode_label.pack(side=tk.RIGHT, padx=10)

    def _create_layout(self):
        mf = tk.Frame(self.window, bg="#0D0D0D")
        mf.pack(fill=tk.BOTH, expand=True)
        lf = tk.Frame(mf, bg="#0D0D0D")
        lf.pack(side=tk.LEFT, fill=tk.BOTH, expand=True)
        tf = tk.Frame(lf, bg="#0D0D0D")
        tf.pack(fill=tk.BOTH, expand=True)
        self.text = tk.Text(tf, bg="#0D0D0D", fg="#F5F5F7",
                            insertbackground="#F5F5F7", font=("SF Mono", 13),
                            wrap="none", undo=True, relief="flat", borderwidth=0)
        self.text.pack(side=tk.LEFT, fill=tk.BOTH, expand=True)
        sc = tk.Scrollbar(tf, command=self.text.yview, bg="#1C1C1E")
        sc.pack(side=tk.RIGHT, fill=tk.Y)
        self.text.config(yscrollcommand=sc.set)
        sf = tk.Frame(self.window, bg="#1C1C1E", height=28)
        sf.pack(fill=tk.X, side=tk.BOTTOM)
        sf.pack_propagate(False)
        self.status_pos = tk.Label(sf, text="行 1 列 1", fg="#888888", bg="#1C1C1E")
        self.status_pos.pack(side=tk.LEFT, padx=20)
        self.status_file = tk.Label(sf, text="未命名", fg="#555555", bg="#1C1C1E")
        self.status_file.pack(side=tk.RIGHT, padx=12)

    def _open_learn_window(self):
        if self.learn_window and self.learn_window.winfo_exists():
            self.learn_window.lift()
            return
        self.learn_window = tk.Toplevel(self.window)
        self.learn_window.title("📘 学习搭子")
        self.learn_window.geometry("520x600")
        self.learn_window.configure(bg="#1C1C1E")
        self.learn_window.minsize(400, 400)
        self.learn_window.transient(self.window)
        tk.Label(self.learn_window, text="📘 AI 学习搭子",
                 fg="#D4AF37", bg="#1C1C1E", font=("Helvetica",16,"bold")).pack(pady=10)

        self.learn_display = tk.Text(self.learn_window, bg="#0D0D0D", fg="#F5F5F7",
                                      font=("Helvetica",10), wrap="word")
        self.learn_display.pack(fill=tk.BOTH, expand=True, padx=10, pady=5)
        sc = tk.Scrollbar(self.learn_display, command=self.learn_display.yview)
        self.learn_display.config(yscrollcommand=sc.set)
        sc.pack(side=tk.RIGHT, fill=tk.Y)
        self.learn_display.insert("1.0", "👋 欢迎使用学习搭子！\n可以问AI任何编程问题。\n")
        self.learn_display.config(state="disabled")

        input_frame = tk.Frame(self.learn_window, bg="#1C1C1E")
        input_frame.pack(fill=tk.X, padx=10, pady=5)
        self.learn_input = tk.Entry(input_frame, bg="#2C2C2E", fg="#F5F5F7",
                                     insertbackground="#F5F5F7", font=("Helvetica",10))
        self.learn_input.pack(side=tk.LEFT, fill=tk.X, expand=True, padx=(0,5), ipady=5)
        self.learn_input.bind("<Return>", lambda e: self._learn_ask())
        tk.Button(input_frame, text="发送", command=self._learn_ask,
                  bg="#D4AF37", fg="#1C1C1E", font=("Helvetica",10), padx=10).pack(side=tk.RIGHT)

        btn_frame = tk.Frame(self.learn_window, bg="#1C1C1E")
        btn_frame.pack(pady=5)
        tk.Button(btn_frame, text="📋 复制对话", command=self._copy_learn,
                  bg="#2C2C2E", fg="#F5F5F7", font=("Helvetica",9), padx=10).pack(side=tk.LEFT, padx=5)
        tk.Button(btn_frame, text="清空对话", command=self._clear_learn,
                  bg="#2C2C2E", fg="#F5F5F7", font=("Helvetica",9), padx=10).pack(side=tk.LEFT, padx=5)
        self.learn_window.protocol("WM_DELETE_WINDOW", self._close_learn)

    def _close_learn(self):
        if self.learn_window:
            self.learn_window.destroy()
            self.learn_window = None

    def _copy_learn(self):
        content = self.learn_display.get("1.0", tk.END)
        if content.strip():
            self.window.clipboard_clear()
            self.window.clipboard_append(content)
            messagebox.showinfo("提示", "已复制对话内容")

    def _clear_learn(self):
        self.learn_display.config(state="normal")
        self.learn_display.delete("1.0", tk.END)
        self.learn_display.insert("1.0", "👋 对话已清空\n")
        self.learn_display.config(state="disabled")

    def _learn_ask(self):
        if not self.online or not self.ai:
            messagebox.showinfo("提示", "请在线模式登录")
            return
        q = self.learn_input.get().strip()
        if not q:
            return
        self.learn_display.config(state="normal")
        self.learn_display.insert(tk.END, f"\n你: {q}\n")
        self.learn_display.see(tk.END)
        self.learn_display.config(state="disabled")
        self.learn_input.delete(0, tk.END)
        threading.Thread(target=self._do_learn_ask, args=(q,), daemon=True).start()

    def _do_learn_ask(self, q):
        try:
            r = self.ai.ask(q)
            self.window.after(0, lambda: self._append_learn(f"AI: {r}\n\n"))
        except Exception as e:
            self.window.after(0, lambda: self._append_learn(f"错误: {str(e)}\n\n"))

    def _append_learn(self, text):
        self.learn_display.config(state="normal")
        self.learn_display.insert(tk.END, text)
        self.learn_display.see(tk.END)
        self.learn_display.config(state="disabled")

    def _load_words(self):
        p = os.path.join(BASE_DIR, "本地词库/关键字.json")
        os.makedirs(os.path.dirname(p), exist_ok=True)
        if not os.path.exists(p):
            with open(p, 'w') as f:
                json.dump({"拼音映射": {"ruguo": "如果", "dayin": "打印", "xunhuan": "循环"}}, f)
        with open(p, 'r') as f:
            self.words = json.load(f)

    def _load_mappings(self):
        self.mapping = {
            "如果": "if", "否则": "else", "否则如果": "elif",
            "循环": "for", "当": "while", "遍历": "for",
            "定义": "def", "返回": "return", "打印": "print",
            "输入": "input", "导入": "import", "类": "class",
            "（": "(", "）": ")", "【": "[", "】": "]",
            "｛": "{", "｝": "}", "“": '"', "”": '"',
            "‘": "'", "’": "'", "：": ":", "；": ";", "，": ",",
        }
        self.lang_mappings = {}

    def _setup_ai(self):
        if self.online and self.api_key:
            try:
                from ai import AIAssistant
                self.ai = AIAssistant(self.api_key, self.mapping, self.lang_mappings)
            except:
                self.ai = None

    def _on_key(self, e):
        if e and e.char:
            c = e.char
            cur = self.text.index(tk.INSERT)
            m = {"（": "(", "）": ")", "【": "[", "】": "]",
                 "｛": "{", "｝": "}", "“": '"', "”": '"',
                 "‘": "'", "’": "'", "：": ":", "；": ";", "，": ","}
            if c in m:
                self.text.delete(f"{cur} -1c", cur)
                self.text.insert(cur, m[c])
                return "break"
        self._update_status()

    def _update_status(self, e=None):
        cur = self.text.index(tk.INSERT)
        l, c = cur.split('.')
        self.status_pos.config(text=f"行 {l} 列 {int(c)+1}")
        self.status_file.config(text=os.path.basename(self.current_file) if self.current_file else "未命名")

    def _on_tab(self, e):
        cur = self.text.index(tk.INSERT)
        ls = f"{cur.split('.')[0]}.0"
        lt = self.text.get(ls, cur)
        if re.match(r'^\s*$', lt):
            self.text.insert(tk.INSERT, "    ")
            return "break"
        word = lt.strip().split()[-1] if lt.strip() else ""
        if word in self.words.get("拼音映射", {}):
            full = self.words["拼音映射"][word]
            start = f"{cur.split('.')[0]}.{max(0, len(lt)-len(word))}"
            self.text.delete(start, cur)
            self.text.insert(cur, full + " ")
            return "break"
        self.text.insert(tk.INSERT, "    ")
        return "break"

    def _new_file(self, e=None):
        self.text.delete("1.0", tk.END)
        self.current_file = None
        self.window.title("SPCNYY - 未命名.spc")
        self.status_file.config(text="未命名")

    def _on_open(self, e=None):
        p = filedialog.askopenfilename(filetypes=[("SPC文件", "*.spc")])
        if not p:
            return
        self.current_file = p
        with open(p, 'r') as f:
            self.text.delete("1.0", tk.END)
            self.text.insert("1.0", f.read())
        self.window.title(f"SPCNYY - {os.path.basename(p)}")
        self.status_file.config(text=os.path.basename(p))

    def _on_save(self, e=None):
        if not self.current_file:
            p = filedialog.asksaveasfilename(defaultextension=".spc", filetypes=[("SPC文件", "*.spc")])
            if not p:
                return
            self.current_file = p
        with open(self.current_file, 'w') as f:
            f.write(self.text.get("1.0", tk.END))
        self.window.title(f"SPCNYY - {os.path.basename(self.current_file)}")
        self.status_file.config(text=os.path.basename(self.current_file))

    def _on_close(self):
        if self.text.get("1.0", tk.END).strip():
            if not messagebox.askyesno("确认", "文件未保存，确定退出吗？"):
                return
        if self.learn_window:
            self.learn_window.destroy()
        self.window.destroy()
        self.root.quit()

    def _run_code(self, e=None):
        from language import translate
        code = translate(self.text.get("1.0", tk.END))
        rw = tk.Toplevel(self.window)
        rw.title("运行输出")
        rw.geometry("600x400")
        rw.configure(bg="#1C1C1E")
        out = scrolledtext.ScrolledText(rw, bg="#0D0D0D", fg="#F5F5F7", font=("SF Mono",11))
        out.pack(fill=tk.BOTH, expand=True, padx=10, pady=10)
        try:
            import io
            from contextlib import redirect_stdout
            f = io.StringIO()
            with redirect_stdout(f):
                exec(code)
            out.insert(tk.END, f.getvalue())
        except Exception as e:
            out.insert(tk.END, f"❌ 错误: {str(e)}")
        out.config(state="disabled")

    def _ai_debug(self):
        if not self.online or not self.ai:
            messagebox.showinfo("提示", "请在线模式登录")
            return
        threading.Thread(target=self._do_debug, daemon=True).start()

    def _do_debug(self):
        try:
            r = self.ai.debug(self.text.get("1.0", tk.END))
            self.window.after(0, lambda: self._show_debug_result(r))
        except Exception as e:
            self.window.after(0, lambda: messagebox.showerror("错误", str(e)))

    def _show_debug_result(self, result):
        rw = tk.Toplevel(self.window)
        rw.title("AI 纠错结果")
        rw.geometry("600x450")
        rw.configure(bg="#1C1C1E")
        tk.Label(rw, text="AI 纠错结果", fg="#D4AF37", bg="#1C1C1E",
                 font=("Helvetica",14,"bold")).pack(pady=10)
        out = scrolledtext.ScrolledText(rw, bg="#0D0D0D", fg="#F5F5F7",
                                        font=("Helvetica",11), wrap="word")
        out.pack(fill=tk.BOTH, expand=True, padx=10, pady=10)
        out.insert(tk.END, result)
        out.config(state="disabled")

    def _export(self):
        from language import translate
        code = translate(self.text.get("1.0", tk.END))
        p = filedialog.asksaveasfilename(defaultextension=".py", filetypes=[("Python文件", "*.py")])
        if p:
            with open(p, 'w') as f:
                f.write(code)
            messagebox.showinfo("导出成功", f"已导出到 {p}")

    def _open_recharge(self):
        try:
            from recharge import show_recharge_window
            show_recharge_window(self.window)
        except:
            import webbrowser
            webbrowser.open("https://platform.deepseek.com/api_keys")

    def _check_balance(self):
        if not self.online or not self.api_key:
            messagebox.showinfo("提示", "请在线模式登录")
            return
        try:
            from recharge import get_balance
            threading.Thread(target=self._do_check, daemon=True).start()
        except:
            messagebox.showerror("错误", "余额查询模块未加载")

    def _do_check(self):
        try:
            from recharge import get_balance
            bal = get_balance(self.api_key)
            self.window.after(0, lambda: messagebox.showinfo("余额", f"当前余额: {bal}"))
        except Exception as e:
            self.window.after(0, lambda: messagebox.showerror("错误", str(e)))
"@ | Out-File -FilePath "editor.py" -Encoding utf8

Write-Host "  ✅ 源文件生成完成" -ForegroundColor Green

# ============================================================
# 5. 创建配置文件
# ============================================================
Write-Host "[5/7] 创建配置文件..." -ForegroundColor Yellow
New-Item -ItemType Directory -Path "习惯文件夹" -Force | Out-Null
New-Item -ItemType Directory -Path "本地词库" -Force | Out-Null
'{"拼音映射":{"ruguo":"如果","dayin":"打印","xunhuan":"循环"}}' | Out-File -FilePath "本地词库/关键字.json" -Encoding utf8
Write-Host "  ✅ 完成" -ForegroundColor Green

# ============================================================
# 6. 编译 EXE
# ============================================================
Write-Host "[6/7] 编译 SPCNYY..." -ForegroundColor Yellow
pyinstaller --onefile --name spcnyy --hidden-import tkinter --hidden-import json --hidden-import re --hidden-import requests --noconfirm main.py 2>&1 | Out-Null

if (Test-Path "dist/spcnyy.exe") {
    Copy-Item "dist/spcnyy.exe" -Destination "spcnyy.exe" -Force
    Write-Host "  ✅ 编译成功: $PROJECT_DIR\spcnyy.exe" -ForegroundColor Green
} else {
    Write-Host "  ❌ 编译失败" -ForegroundColor Red
    Read-Host "按 Enter 退出"
    exit 1
}

# ============================================================
# 7. 创建桌面快捷方式
# ============================================================
Write-Host "[7/7] 创建桌面快捷方式..." -ForegroundColor Yellow
$WshShell = New-Object -ComObject WScript.Shell
$Shortcut = $WshShell.CreateShortcut("$env:USERPROFILE\Desktop\SPCNYY.lnk")
$Shortcut.TargetPath = "$PROJECT_DIR\spcnyy.exe"
$Shortcut.WorkingDirectory = "$PROJECT_DIR"
$Shortcut.Save()
Write-Host "  ✅ 完成" -ForegroundColor Green

Write-Host ""
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "  SPCNYY Windows 编译完成！" -ForegroundColor Yellow
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "  可执行文件: $PROJECT_DIR\spcnyy.exe" -ForegroundColor Green
Write-Host "  桌面快捷方式: SPCNYY.lnk" -ForegroundColor Green
Write-Host ""
Write-Host "  📘 搭子位置: 顶部工具栏「📘 搭子」按钮" -ForegroundColor Cyan
Write-Host "  点击后弹出独立窗口，可问AI任何问题" -ForegroundColor Cyan
Write-Host ""
Write-Host "  运行: 双击桌面 SPCNYY.lnk 或 $PROJECT_DIR\spcnyy.exe" -ForegroundColor Yellow
Write-Host "==========================================" -ForegroundColor Cyan
Read-Host "按 Enter 退出"