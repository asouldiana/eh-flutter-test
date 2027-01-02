"""原神联机乐器 Windows 版启动器。

把 WindsongLyre-Sim 的页面与乐器采样打包在 exe 里，
启动时在本机开一个只监听 127.0.0.1 的小 HTTP 服务再打开窗口，
避免直接打开本地文件时浏览器进入兼容模式（同音重弹截断、转调失效）。
离线可用，不需要登录，不需要打开原神。
原项目：https://github.com/VanillaNahida/WindsongLyre-Sim（GPL-3.0）
"""
import functools
import http.server
import os
import sys
import threading
import webbrowser


def web_root():
    base = getattr(sys, "_MEIPASS", os.path.dirname(os.path.abspath(__file__)))
    return os.path.join(base, "web")


def start_server(root):
    class Quiet(http.server.SimpleHTTPRequestHandler):
        def log_message(self, *args):
            pass

    handler = functools.partial(Quiet, directory=root)
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server.server_address[1]


def main():
    port = start_server(web_root())
    url = f"http://127.0.0.1:{port}/index.html"
    try:
        import webview

        webview.create_window(
            "原神联机乐器", url, width=1280, height=800, min_size=(900, 600)
        )
        webview.start()
    except Exception:
        webbrowser.open(url)
        threading.Event().wait()


if __name__ == "__main__":
    main()
