#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""原神联机乐器（Windows 第一版）

21 键风之琴：键盘 QWERTYU / ASDFGHJ / ZXCVBNM 三排，鼠标可点，
多键同按，音量调节，音色切换。单人离线可用，不需登录、不需原神。
在线房间 / 聆听为第一版界面与本地模拟状态，真实跨机联机后续接入。
"""
import math
import random
import string
import threading
import tkinter as tk
from tkinter import ttk

import numpy as np

try:
    import sounddevice as sd
except Exception:  # pragma: no cover
    sd = None

SAMPLE_RATE = 44100
ROWS = [
    ("QWERTYU", 6),   # 高音 do..si
    ("ASDFGHJ", 5),   # 中音
    ("ZXCVBNM", 4),   # 低音
]
SCALE = [0, 2, 4, 5, 7, 9, 11]          # C 大调
NOTE_NAMES = ["do", "re", "mi", "fa", "sol", "la", "si"]
TIMBRES = {
    "风之琴": [(1, 1.0), (2, 0.45), (3, 0.18), (4, 0.06)],
    "钢琴":   [(1, 1.0), (2, 0.55), (3, 0.32), (4, 0.16), (5, 0.07)],
    "吉他":   [(1, 1.0), (2, 0.35), (3, 0.22), (4, 0.10), (6, 0.04)],
    "八音盒": [(1, 0.8), (3, 0.45), (5, 0.20), (7, 0.08)],
}
DECAY = {"风之琴": 2.6, "钢琴": 2.0, "吉他": 2.2, "八音盒": 3.4}


def freq_of(octave, degree):
    midi = 12 * (octave + 1) + SCALE[degree]   # C4 = 60
    return 440.0 * 2 ** ((midi - 69) / 12)


class Synth:
    """多声部合成：每个音一个 voice，回调里混音，支持多键同按。"""

    def __init__(self):
        self.voices = []          # dict(freq, t, timbre)
        self.lock = threading.Lock()
        self.volume = 0.8
        self.stream = None
        if sd is not None:
            try:
                self.stream = sd.OutputStream(
                    samplerate=SAMPLE_RATE, channels=1, dtype="float32",
                    blocksize=512, callback=self._callback)
                self.stream.start()
            except Exception:
                self.stream = None

    def note_on(self, freq, timbre):
        with self.lock:
            self.voices.append({"freq": freq, "t": 0.0, "timbre": timbre})
            if len(self.voices) > 64:
                self.voices = self.voices[-64:]

    def _callback(self, outdata, frames, time_info, status):
        t = np.arange(frames) / SAMPLE_RATE
        mix = np.zeros(frames, dtype=np.float64)
        with self.lock:
            alive = []
            for v in self.voices:
                tt = v["t"] + t
                env = np.exp(-DECAY[v["timbre"]] * tt) * np.minimum(1.0, tt * 200)
                wave = np.zeros(frames)
                for harm, amp in TIMBRES[v["timbre"]]:
                    wave += amp * np.sin(2 * np.pi * v["freq"] * harm * tt)
                mix += wave * env
                v["t"] += frames / SAMPLE_RATE
                if v["t"] < 4.0:
                    alive.append(v)
            self.voices = alive
        mix = np.tanh(mix * 0.35) * self.volume
        outdata[:, 0] = mix.astype(np.float32)


class App(tk.Tk):
    def __init__(self):
        super().__init__()
        self.title("原神联机乐器")
        self.geometry("980x640")
        self.minsize(860, 560)
        self.configure(bg="#f6f1e7")
        self.synth = Synth()
        self.timbre = tk.StringVar(value="风之琴")
        self.volume = tk.DoubleVar(value=80)
        self.room_code = tk.StringVar(value="")
        self.status = tk.StringVar(value="单人模式 · 离线可用，键盘或鼠标直接弹")
        self.buttons = {}
        self.pressed = set()
        self._build()
        self.bind_all("<KeyPress>", self._key_press)
        self.bind_all("<KeyRelease>", self._key_release)
        self.focus_set()

    # ---------- 界面 ----------
    def _build(self):
        top = tk.Frame(self, bg="#f6f1e7")
        top.pack(fill="x", padx=24, pady=(18, 6))
        tk.Label(top, text="原神联机乐器", font=("Microsoft YaHei UI", 26, "bold"),
                 bg="#f6f1e7", fg="#4a3b28").pack(side="left")
        tk.Label(top, text="21 键风之琴", font=("Microsoft YaHei UI", 13),
                 bg="#f6f1e7", fg="#8a7a5f").pack(side="left", padx=14, pady=(10, 0))

        bar = tk.Frame(self, bg="#f6f1e7")
        bar.pack(fill="x", padx=24, pady=8)
        tk.Label(bar, text="音色", bg="#f6f1e7", font=("Microsoft YaHei UI", 11)).pack(side="left")
        for name in TIMBRES:
            tk.Radiobutton(bar, text=name, value=name, variable=self.timbre,
                           bg="#f6f1e7", font=("Microsoft YaHei UI", 11),
                           activebackground="#f6f1e7").pack(side="left", padx=4)
        tk.Label(bar, text="音量", bg="#f6f1e7", font=("Microsoft YaHei UI", 11)).pack(side="left", padx=(22, 4))
        ttk.Scale(bar, from_=0, to=100, variable=self.volume, length=180,
                  command=lambda _v: setattr(self.synth, "volume", self.volume.get() / 100)).pack(side="left")

        room = tk.LabelFrame(self, text="在线房间 / 聆听", bg="#f6f1e7",
                             font=("Microsoft YaHei UI", 11), fg="#4a3b28")
        room.pack(fill="x", padx=24, pady=6)
        tk.Button(room, text="创建房间", font=("Microsoft YaHei UI", 11),
                  command=self._create_room).pack(side="left", padx=8, pady=8)
        tk.Entry(room, textvariable=self.room_code, width=14,
                 font=("Consolas", 12)).pack(side="left", padx=4)
        tk.Button(room, text="加入房间", font=("Microsoft YaHei UI", 11),
                  command=self._join_room).pack(side="left", padx=4)
        tk.Button(room, text="聆听模式", font=("Microsoft YaHei UI", 11),
                  command=self._listen).pack(side="left", padx=4)
        tk.Button(room, text="回到单人", font=("Microsoft YaHei UI", 11),
                  command=lambda: self.status.set("单人模式 · 离线可用，键盘或鼠标直接弹")).pack(side="left", padx=4)
        tk.Label(room, textvariable=self.status, bg="#f6f1e7", fg="#6b5a40",
                 font=("Microsoft YaHei UI", 11)).pack(side="left", padx=14)

        keys = tk.Frame(self, bg="#f6f1e7")
        keys.pack(expand=True, fill="both", padx=24, pady=14)
        for r, (letters, octave) in enumerate(ROWS):
            row = tk.Frame(keys, bg="#f6f1e7")
            row.pack(expand=True, fill="both", pady=5)
            for i, ch in enumerate(letters):
                btn = tk.Button(
                    row, text=f"{ch}\n{NOTE_NAMES[i]}{octave}",
                    font=("Microsoft YaHei UI", 15, "bold"),
                    bg="#fffaf0", fg="#4a3b28", activebackground="#ffe3a3",
                    relief="ridge", bd=2, cursor="hand2")
                btn.pack(side="left", expand=True, fill="both", padx=4)
                btn.bind("<ButtonPress-1>", lambda _e, c=ch: self._play(c))
                btn.bind("<ButtonRelease-1>", lambda _e, c=ch: self._highlight(c, False))
                self.buttons[ch] = (btn, freq_of(octave, i))

        tk.Label(self, text="键盘 QWERTYU / ASDFGHJ / ZXCVBNM 三排对应高 / 中 / 低音，可多键同按合奏",
                 bg="#f6f1e7", fg="#8a7a5f", font=("Microsoft YaHei UI", 11)).pack(pady=(0, 14))

    # ---------- 演奏 ----------
    def _highlight(self, ch, on):
        btn, _ = self.buttons[ch]
        btn.configure(bg="#ffd97a" if on else "#fffaf0")

    def _play(self, ch):
        _, freq = self.buttons[ch]
        self.synth.volume = self.volume.get() / 100
        self.synth.note_on(freq, self.timbre.get())
        self._highlight(ch, True)
        self.after(260, lambda: ch not in self.pressed and self._highlight(ch, False))

    def _key_press(self, event):
        ch = event.char.upper()
        if ch in self.buttons and ch not in self.pressed:
            # 输入框里打字时不触发演奏
            if isinstance(self.focus_get(), tk.Entry):
                return
            self.pressed.add(ch)
            self._play(ch)

    def _key_release(self, event):
        ch = event.char.upper()
        self.pressed.discard(ch)
        if ch in self.buttons:
            self._highlight(ch, False)

    # ---------- 房间（第一版本地模拟） ----------
    def _create_room(self):
        code = "".join(random.choices(string.ascii_uppercase + string.digits, k=6))
        self.room_code.set(code)
        self.status.set(f"房间 {code} 已创建（本地模拟）· 把房间号发给朋友")

    def _join_room(self):
        code = self.room_code.get().strip().upper()
        if code:
            self.status.set(f"已加入房间 {code}（本地模拟）· 一起弹吧")
        else:
            self.status.set("先输入房间号，再点加入房间")

    def _listen(self):
        code = self.room_code.get().strip().upper() or "------"
        self.status.set(f"聆听模式 · 房间 {code}（本地模拟）")


if __name__ == "__main__":
    App().mainloop()
