#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
UNPLAYED ACT — процедурный саундтрек и зимние звуки (tools/gen_music.py)
=======================================================================
Оригинальная музыка и SFX синтезируются с нуля: никаких внешних сэмплов,
скачиваний и сторонних библиотек, кроме numpy (проверяется при запуске).
Формат: WAV, 16-bit PCM, 44100 Hz, stereo. Все треки — бесшовные петли:
события и хвосты реверберации заворачиваются по кругу (circular wrap),
поэтому стык петли не имеет щелчка и не требует fade на краях.

Запуск (из корня проекта):
    python tools/gen_music.py                 # сгенерировать всё + проверить
    python tools/gen_music.py --only menu     # только треки, чьё имя содержит "menu"
    python tools/gen_music.py --verify-only   # только проверить готовые файлы
    python tools/gen_music.py --debug         # печать уровней шин при сборке
    python tools/gen_music.py --list          # список названий и параметров

Результат: assets/audio/music/*.wav
  • 6 петель: menu_theme, town_theme, theater_theme, tension_theme,
    finale_theme, snow_ambience
  • 11 SFX: sfx_step_snow_1..3, sfx_step_wood_1..2, sfx_ui_move,
    sfx_ui_select, sfx_ui_back, sfx_door_creak, sfx_paper, sfx_snow_whoosh

Для петлевых WAV в файл добавлен стандартный RIFF-чанк smpl (loop forward,
0..N-1), поэтому Godot при импорте с настройкой "Detect From WAV" (по
умолчанию) сам включает зацикливание; при желании loop можно задать вручную.
"""
from __future__ import annotations

import argparse
import math
import os
import random
import struct
import sys
import time
import wave
from collections import OrderedDict

try:
    import numpy as np
except ImportError:  # pragma: no cover
    sys.stderr.write(
        "ОШИБКА: для генерации нужен numpy (синтез и FFT-реверберация).\n"
        "Установите:  python -m pip install numpy\n"
    )
    sys.exit(2)

# ---------------------------------------------------------------------------
# Константы
# ---------------------------------------------------------------------------
SR = 44100
BITS = 16
HERE = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = os.path.normpath(os.path.join(HERE, "..", "assets", "audio", "music"))

TABLE_SIZE = 4096
TABLE_X = np.linspace(0.0, 1.0, TABLE_SIZE + 1)
_TABLES = {}
_NOTE_OFFS = {
    "C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5,
    "F#": 6, "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11,
}
TWO_PI = 2.0 * math.pi


# ---------------------------------------------------------------------------
# Базовые измерения и ноты
# ---------------------------------------------------------------------------
def lin(db: float) -> float:
    """dBFS -> линейный коэффициент."""
    return 10.0 ** (db / 20.0)


def db(x) -> float:
    """Линейная амплитуда -> dBFS (безопасно для нуля)."""
    return 20.0 * math.log10(max(float(x), 1e-12))


def rms(x) -> float:
    """RMS многоканального/одноканального массива."""
    a = np.asarray(x, dtype=np.float64)
    return float(np.sqrt(np.mean(a * a))) if a.size else 0.0


def rms_db(x) -> float:
    return db(rms(x))


def peak(x) -> float:
    return float(np.max(np.abs(x))) if np.size(x) else 0.0


def peak_db(x) -> float:
    return db(peak(x))


def parse_note(name: str):
    """'A4' / 'C#5' / 'Bb2' -> (midi, freq)."""
    s = name.strip()
    i = len(s)
    while i > 0 and (s[i - 1].isdigit() or s[i - 1] == "-"):
        i -= 1
    pitch, octave = s[:i], int(s[i:])
    if pitch not in _NOTE_OFFS:
        raise ValueError("Неизвестная нота: %r" % name)
    midi = _NOTE_OFFS[pitch] + 12 * (octave + 1)
    return midi, 440.0 * 2.0 ** ((midi - 69) / 12.0)


def hz(name: str) -> float:
    return parse_note(name)[1]


def midi_hz(midi: float) -> float:
    return 440.0 * 2.0 ** ((midi - 69.0) / 12.0)


def clamp(v, lo, hi):
    return lo if v < lo else hi if v > hi else v


# ---------------------------------------------------------------------------
# Панорама / стерео
# ---------------------------------------------------------------------------
def pan_mono(sig, pan: float = 0.0):
    """Моно -> стерео с equal-power панорамой (центр = 1.0 в обоих каналах)."""
    pan = clamp(pan, -1.0, 1.0)
    a = (pan + 1.0) * (math.pi / 4.0)
    gl = math.cos(a) * math.sqrt(2.0)
    gr = math.sin(a) * math.sqrt(2.0)
    return np.stack([sig * gl, sig * gr], axis=1)


def pan_stereo(sig, pan: float = 0.0):
    """Баланс уже стереосигнала (без усиления)."""
    if pan == 0.0:
        return sig
    pan = clamp(pan, -1.0, 1.0)
    out = sig.copy()
    out[:, 0] *= 1.0 - max(0.0, pan)
    out[:, 1] *= 1.0 + min(0.0, pan)
    return out


def as_stereo(sig, pan: float = 0.0):
    a = np.asarray(sig, dtype=np.float64)
    if a.ndim == 1:
        return pan_mono(a, pan)
    if pan:
        return pan_stereo(a, pan)
    return a


# ---------------------------------------------------------------------------
# Линейные/циклические FFT-фильтры (zero-phase, без scipy)
# ---------------------------------------------------------------------------
def band_shape(freqs, lo=None, hi=None, order: int = 2):
    """Гладкая АЧХ полосы: highpass(lo) * lowpass(hi), порядок order (12 дБ/окт на 2)."""
    f = np.maximum(freqs, 1e-6)
    h = np.ones_like(f)
    if lo:
        h *= (f / lo) ** order / np.sqrt(1.0 + (f / lo) ** (2 * order))
    if hi:
        h *= 1.0 / np.sqrt(1.0 + (f / hi) ** (2 * order))
    return h


def filter_circular(x, lo=None, hi=None, order: int = 2):
    """Zero-phase фильтр по кругу (для петель: результат периодичен)."""
    x = np.asarray(x, dtype=np.float64)
    n = len(x)
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    h = band_shape(freqs, lo, hi, order)
    if x.ndim == 1:
        return np.fft.irfft(np.fft.rfft(x) * h, n=n)
    out = np.empty_like(x)
    for ch in range(x.shape[1]):
        out[:, ch] = np.fft.irfft(np.fft.rfft(x[:, ch]) * h, n=n)
    return out


def filter_linear(x, lo=None, hi=None, order: int = 2):
    """Zero-phase фильтр для коротких сигналов (с нулевым паддингом)."""
    x = np.asarray(x, dtype=np.float64)
    n = len(x)
    if n == 0:
        return x
    nfft = 1 << int(math.ceil(math.log2(2 * n + 8)))
    freqs = np.fft.rfftfreq(nfft, 1.0 / SR)
    h = band_shape(freqs, lo, hi, order)
    if x.ndim == 1:
        return np.fft.irfft(np.fft.rfft(x, nfft) * h, n=nfft)[:n]
    out = np.empty_like(x)
    for ch in range(x.shape[1]):
        out[:, ch] = np.fft.irfft(np.fft.rfft(x[:, ch], nfft) * h, n=nfft)[:n]
    return out


def band_noise_pair(n: int, rng, lo: float, hi: float, order: int = 2, corr: float = 0.6):
    """Периодический (по кругу) стерео-шум в полосе lo..hi. Возвращает L, R (RMS=1)."""
    n = int(n)
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    shape = band_shape(freqs, lo, hi, order)
    shape[0] = 0.0

    def one():
        y = np.fft.irfft(np.fft.rfft(rng.standard_normal(n)) * shape, n=n)
        return y / (rms(y) + 1e-12)

    m, a, b = one(), one(), one()
    c = math.sqrt(clamp(corr, 0.0, 1.0))
    s = math.sqrt(max(0.0, 1.0 - c * c))
    return c * m + s * a, c * m + s * b


def band_noise(n: int, rng, lo: float, hi: float, order: int = 2, corr: float = 0.6):
    """Линейный (не периодический) стерео-шум в полосе lo..hi. Возвращает (n, 2)."""
    n = int(n)
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    shape = band_shape(freqs, lo, hi, order)
    shape[0] = 0.0

    def one():
        y = np.fft.irfft(np.fft.rfft(rng.standard_normal(n)) * shape, n=n)
        return y / (rms(y) + 1e-12)

    m, a, b = one(), one(), one()
    c = math.sqrt(clamp(corr, 0.0, 1.0))
    s = math.sqrt(max(0.0, 1.0 - c * c))
    return np.stack([c * m + s * a, c * m + s * b], axis=1)


def slow_env(n: int, rng, cycles=(1, 2, 3), depths=(0.30, 0.20, 0.12),
             base: float = 0.35, sharp: float = 1.6):
    """Периодическая (по кругу) медленная огибающая ветра: 0..1."""
    t = np.arange(int(n), dtype=np.float64) / float(n)
    env = np.full(int(n), base, dtype=np.float64)
    for k, d in zip(cycles, depths):
        env += d * np.sin(TWO_PI * k * t + rng.uniform(0.0, TWO_PI))
    env = np.clip(env, 0.0, None) ** sharp
    m = env.max()
    return env / m if m > 1e-12 else env


# ---------------------------------------------------------------------------
# Wavetable-осцилляторы (band-limited, с зашитым low-pass)
# ---------------------------------------------------------------------------
def table_for(freq: float, fc: float, tilt: float = 1.0, kind: str = "saw",
              even: float = 1.0, cap: int = 64):
    """Однопериодная таблица (RMS=1) с гармониками 1/k^tilt и спадом на fc.

    Частоты гармоник ограничены 0.45*SR (без алиасинга) и ~3.4*fc.
    Фазы гармоник детерминированно «размазаны» — мягче атака, меньше пиков.
    """
    key = (round(float(freq), 4), round(float(fc), 2), round(float(tilt), 3),
           kind, round(float(even), 3), cap)
    tab = _TABLES.get(key)
    if tab is not None:
        return tab
    k_max = max(1, min(cap, int(0.45 * SR / freq)))
    if fc:
        k_max = max(1, min(k_max, int(max(1.0, 3.4 * fc / freq))))
    k = np.arange(1, k_max + 1, dtype=np.float64)
    if kind == "saw":
        a = 1.0 / k ** tilt
    elif kind == "square":
        a = np.where(k % 2 == 1, 1.0, 0.0) / k ** tilt
    elif kind == "tri":
        a = np.where(k % 2 == 1, 1.0, 0.0) / k ** (2.0 * tilt)
        a *= np.where(((k - 1.0) / 2.0) % 2 == 0, 1.0, -1.0)
    else:
        raise ValueError("unknown table kind: %s" % kind)
    if fc:
        a *= 1.0 / np.sqrt(1.0 + (k * freq / fc) ** 4)
    if even != 1.0:
        a *= np.where(k % 2 == 0, even, 1.0)
    phases = TWO_PI * ((k * k * 0.7548776662 + k * 0.5698402910) % 1.0)
    x = TABLE_X[:TABLE_SIZE]
    t = np.zeros(TABLE_SIZE, dtype=np.float64)
    for kk, aa, pp in zip(k, a, phases):
        t += aa * np.sin(TWO_PI * kk * x + pp)
    r = math.sqrt(float(np.mean(t * t)))
    t = t / r if r > 1e-12 else np.sin(TWO_PI * x)
    t = np.append(t, t[0])
    _TABLES[key] = t
    return t


def wt_read(tab, phase):
    """Чтение таблицы по фазе в циклах (линейная интерполяция)."""
    return np.interp(phase % 1.0, TABLE_X, tab)


def wt_osc(freq: float, n: int, tab, phase0: float = 0.0, rate: float = 5.0,
           vib_depth: float = 0.0, vib_delay: float = 0.0, vib_phase: float = 0.0,
           drift: float = 0.0):
    """Осциллятор по таблице: константа + вибрато (глубина в долях) + дрейф."""
    t = np.arange(int(n), dtype=np.float64) / SR
    if vib_depth <= 0.0 and drift <= 0.0:
        phase = phase0 + freq * t
    else:
        f = np.full(int(n), float(freq))
        if vib_depth > 0.0:
            ramp = np.clip((t - vib_delay) / 0.35, 0.0, 1.0)
            f *= 1.0 + vib_depth * ramp * np.sin(TWO_PI * rate * t + vib_phase)
        if drift > 0.0:
            f *= 1.0 + drift * np.sin(TWO_PI * 0.11 * t + vib_phase * 0.37)
        phase = phase0 + np.cumsum(f) / SR
    return wt_read(tab, phase)


# ---------------------------------------------------------------------------
# Реверберация (синтетические импульсные отклики + FFT-свёртка)
# ---------------------------------------------------------------------------
def make_ir(rt60: float = 3.8, pre_delay: float = 0.028, bright: float = 0.5,
            seed: int = 1, hp: float = 110.0, lp: float = 6000.0,
            length=None, early: bool = True):
    """Стерео-импульсный отклик: шум с экспоненциальным спадом по полосам.

    Низы затухают дольше верхов (как в реальном зале); каналы независимы;
    энергия каждого канала нормируется к 1, так что wet_RMS ~= send_RMS.
    """
    rng = np.random.default_rng(seed)
    if length is None:
        length = min(rt60 * 1.32 + 0.25, 8.0)
    n = int(length * SR)
    t = np.arange(n, dtype=np.float64) / SR
    freqs = np.fft.rfftfreq(n, 1.0 / SR)

    def ir_band(spec, lo, hi, order=2):
        y = np.fft.irfft(spec * band_shape(freqs, lo, hi, order), n=n)
        return y / (rms(y) + 1e-12)

    ir = np.zeros((n, 2), dtype=np.float64)
    for ch in range(2):
        spec = np.fft.rfft(rng.standard_normal(n))
        low = ir_band(spec, 60.0, 520.0)
        mid = ir_band(spec, 400.0, 2400.0)
        high = ir_band(spec, 1900.0, 10000.0)
        d_low = 10.0 ** (-3.0 * t / (rt60 * 1.10))
        d_mid = 10.0 ** (-3.0 * t / (rt60 * 0.92))
        d_high = 10.0 ** (-3.0 * t / (rt60 * (0.36 + 0.34 * bright)))
        sig = 0.90 * low * d_low + 1.00 * mid * d_mid + (0.20 + 0.60 * bright) * high * d_high
        if early:
            # несколько ранних отражений — «стены» зала
            for _ in range(7):
                tt = rng.uniform(0.009, 0.085)
                amp = rng.uniform(0.10, 0.34) * math.exp(-tt * 9.0)
                i = int(tt * SR)
                if 0 <= i < n - 16:
                    sig[i] += amp if rng.random() < 0.5 else -amp
        fade = int(0.004 * SR)
        sig[:fade] *= np.linspace(0.0, 1.0, fade)
        ir[:, ch] = sig
    for ch in range(2):
        ir[:, ch] = filter_circular(ir[:, ch], lo=hp, hi=lp, order=2)
    pd = int(pre_delay * SR)
    if pd > 0:
        ir = np.vstack([np.zeros((pd, 2), dtype=np.float64), ir])[:n]
    for ch in range(2):
        e = math.sqrt(float(np.sum(ir[:, ch] ** 2)))
        if e > 1e-12:
            ir[:, ch] /= e
    return ir


def circular_convolve(sig, ir):
    """Круговая свёртка: реверберация бесшовно заворачивается через стык петли."""
    L = len(sig)
    m = min(L, len(ir))
    irp = np.zeros((L, 2), dtype=np.float64)
    irp[:m] = ir[:m]
    out = np.empty((L, 2), dtype=np.float64)
    for ch in range(2):
        out[:, ch] = np.fft.irfft(np.fft.rfft(sig[:, ch]) * np.fft.rfft(irp[:, ch]), n=L)
    return out


def linear_convolve(sig, ir):
    """Линейная свёртка стерео-сигнала с стерео-IR; длина len(sig)+len(ir)-1."""
    sig = as_stereo(sig)
    n = len(sig) + len(ir) - 1
    nfft = 1 << int(math.ceil(math.log2(n)))
    out = np.zeros((n, 2), dtype=np.float64)
    for ch in range(2):
        out[:, ch] = np.fft.irfft(
            np.fft.rfft(sig[:, ch], nfft) * np.fft.rfft(ir[:, ch], nfft), n=nfft
        )[:n]
    return out


def add_reverb(sig, ir, wet: float = 0.3, tail: float = 0.05, length=None):
    """Сухой сигнал + линейная реверберация (для SFX). Возвращает (len, 2)."""
    sig = as_stereo(sig)
    wet_sig = linear_convolve(sig, ir)
    n = len(sig) if length is None else len(sig)
    n_out = min(len(wet_sig), n + int(tail * SR)) if length is None else length
    out = np.zeros((n_out, 2), dtype=np.float64)
    m = min(n, n_out)
    out[:m] += sig[:m]
    m2 = min(len(wet_sig), n_out)
    out[:m2] += wet * wet_sig[:m2]
    return out


# ---------------------------------------------------------------------------
# Шина / микшер трека
# ---------------------------------------------------------------------------
def add_wrapped(buf, sig, start: int):
    """Добавить сигнал в циклический буфер с заворотом хвоста в начало."""
    L = len(buf)
    n = len(sig)
    if n == 0 or L == 0:
        return
    start %= L
    pos = 0
    while pos < n:
        chunk = min(L - start, n - pos)
        buf[start:start + chunk] += sig[pos:pos + chunk]
        pos += chunk
        start = 0


def add_linear(buf, sig, start: int, gain: float = 1.0):
    """Добавить сигнал в линейный буфер (без заворота, с обрезкой по краям)."""
    n = len(sig)
    if n == 0:
        return
    if start < 0:
        sig = sig[-start:]
        n = len(sig)
        start = 0
    if start >= len(buf) or n == 0:
        return
    m = min(n, len(buf) - start)
    buf[start:start + m] += sig[:m] * gain


def chorus_circular(x, rate: float = 0.24, depth_ms: float = 2.4, base_ms: float = 13.0,
                    mix: float = 0.3, phase_l: float = 0.0, phase_r: float = 2.1):
    """Лёгкий хорус с круговой задержкой (для пэдов/струнных/электропиано)."""
    x = np.asarray(x, dtype=np.float64)
    L = len(x)
    t = np.arange(L, dtype=np.float64) / SR
    idx_base = np.arange(L, dtype=np.float64)
    y = np.zeros_like(x)
    for ch, ph in ((0, phase_l), (1, phase_r)):
        for k, (rmul, off) in enumerate(((1.0, 0.0), (0.57, 3.5))):
            d = (base_ms + off + depth_ms * np.sin(TWO_PI * rate * rmul * t + ph + 1.3 * k)) * 0.001 * SR
            idx = (idx_base - d) % L
            i0 = np.floor(idx).astype(np.int64)
            fr = idx - i0
            i0 %= L
            i1 = (i0 + 1) % L
            y[:, ch] += x[i0, ch] * (1.0 - fr) + x[i1, ch] * fr
    y *= 0.5
    return x * (1.0 - mix) + y * mix


class Track:
    """Микшер трека: именованные шины + общая шина посыла в реверберацию.

    При loop=True добавление идёт по кругу (длина L), поэтому любые хвосты
    автоматически заворачиваются в начало — стык петли бесшовный.
    """

    def __init__(self, name: str, length_s: float, seed: int = 0, loop: bool = True):
        self.name = name
        self.L = int(round(length_s * SR))
        self.length_s = self.L / SR
        self.loop = loop
        self.rng = np.random.default_rng(seed)
        self.np_rng = self.rng
        self.buses = OrderedDict()
        self.send = np.zeros((self.L, 2), dtype=np.float64)
        self.debug = False

    def add(self, bus: str, start_s: float, sig, gain: float = 1.0, send: float = 0.0,
            pan: float = 0.0):
        if sig is None or len(sig) == 0:
            return
        sig = as_stereo(sig, pan)
        buf = self.buses.get(bus)
        if buf is None:
            buf = np.zeros((self.L, 2), dtype=np.float64)
            self.buses[bus] = buf
        start = int(round(start_s * SR))
        if self.loop:
            add_wrapped(buf, sig, start) if gain == 1.0 else add_wrapped(buf, sig * gain, start)
            if send:
                add_wrapped(self.send, sig * (gain * send), start)
        else:
            add_linear(buf, sig, start, gain)
            if send:
                add_linear(self.send, sig, start, gain * send)

    def add_bed(self, bus: str, sig, gain: float = 1.0, send: float = 0.0):
        """Добавить периодическую подложку длиной ровно L (ветер, гул, шум)."""
        sig = as_stereo(sig)
        if len(sig) != self.L:
            raise ValueError("bed length mismatch: %d vs %d" % (len(sig), self.L))
        buf = self.buses.get(bus)
        if buf is None:
            buf = np.zeros((self.L, 2), dtype=np.float64)
            self.buses[bus] = buf
        buf += sig * gain
        if send:
            self.send += sig * (gain * send)

    def render(self, ir=None, wet_gain: float = 1.0, chorus=None, debug: bool = False):
        """Суммирует шины (+ опционально хорус на выбранных) и добавляет реверб."""
        dry = np.zeros((self.L, 2), dtype=np.float64)
        infos = []
        for name, buf in self.buses.items():
            if chorus and name in chorus:
                params = chorus[name] if isinstance(chorus[name], dict) else {}
                buf = chorus_circular(buf, **params)
            dry += buf
            infos.append((name, rms_db(buf), peak_db(buf)))
        out = dry
        if ir is not None:
            wet = circular_convolve(self.send, ir)
            out = dry + wet * wet_gain
            infos.append(("(reverb)", rms_db(wet * wet_gain), peak_db(wet * wet_gain)))
            infos.append(("(send)", rms_db(self.send), peak_db(self.send)))
        if debug or self.debug:
            print("  [%s] bus levels (dry, before master):" % self.name)
            for name, r, p in infos:
                print("      %-10s rms %6.1f dBFS   peak %6.1f dBFS" % (name, r, p))
            print("      %-10s rms %6.1f dBFS   peak %6.1f dBFS" % ("(mix)", rms_db(out), peak_db(out)))
        return out


class SfxBuf:
    """Линейный буфер для коротких SFX."""

    def __init__(self, dur: float, seed: int = 0):
        self.n = int(round(dur * SR))
        self.buf = np.zeros((self.n, 2), dtype=np.float64)
        self.rng = np.random.default_rng(seed)
        self.np_rng = self.rng

    def add(self, sig, start: float = 0.0, gain: float = 1.0, pan: float = 0.0, send: float = 0.0):
        sig = as_stereo(sig, pan)
        add_linear(self.buf, sig, int(round(start * SR)), gain)


# ---------------------------------------------------------------------------
# Мастеринг и запись WAV
# ---------------------------------------------------------------------------
def soft_limit(x, ceiling: float, knee_ratio: float = 0.72):
    """Мягкий лимитер (tanh): линейно ниже knee, плавно до ceiling выше."""
    a = np.abs(x)
    k = ceiling * knee_ratio
    over = a > k
    if not np.any(over):
        return x
    y = x.copy()
    span = ceiling - k
    y[over] = np.sign(x[over]) * (k + span * np.tanh((a[over] - k) / span))
    return y


def narrow_low_side(x, xover: float = 110.0, amount: float = 0.7):
    """Поджать стерео-ширину низа: side ниже xover ослабляется (бас — по центру)."""
    m = (x[:, 0] + x[:, 1]) * 0.5
    s = (x[:, 0] - x[:, 1]) * 0.5
    s_low = filter_circular(s, lo=None, hi=xover, order=2)
    s = s - amount * s_low
    return np.stack([m + s, m - s], axis=1)


def master_loop(x, rms_target_db: float = -20.0, peak_ceiling_db: float = -3.8,
                peak_goal_db: float = -4.0, rms_floor_db: float = -22.5,
                mono_bass_hz: float = 110.0, hp_hz: float = 30.0):
    """Мастеринг петли: HPF, моно-низ, RMS-нормализация, контроль пика.

    Если пик выше ceiling — уровень слегка опускается (в пределах rms_floor),
    чтобы не применять жёсткий лимитер; мягкий лимитер — только как страховка.
    Итог: пик в -6..-3 dBFS, RMS в -24..-18 dBFS.
    """
    x = np.asarray(x, dtype=np.float64)
    x = filter_circular(x, lo=hp_hz, hi=None, order=2)
    x -= x.mean(axis=0, keepdims=True)
    if mono_bass_hz:
        x = narrow_low_side(x, mono_bass_hz, 0.7)
    cur_rms = rms(x)
    if cur_rms < 1e-9:
        raise RuntimeError("пустой микс")
    x = x * (lin(rms_target_db) / cur_rms)
    p = peak_db(x)
    if p > peak_ceiling_db:
        cut = p - peak_ceiling_db
        rms_t = max(rms_floor_db, rms_target_db - cut)
        x *= lin(rms_t - rms_target_db)
        p = peak_db(x)
        if p > peak_ceiling_db + 0.12:
            x = soft_limit(x, lin(peak_ceiling_db))
            r = rms(x)
            if r > 1e-9:
                x *= lin(rms_t) / r
    p, r = peak_db(x), rms_db(x)
    # если пик слишком тихий (высокий крест-фактор) — подтянуть к peak_goal, не выходя за RMS -18.8
    if p < peak_goal_db - 0.7:
        boost = min(peak_goal_db - p, -18.8 - r)
        if boost > 0.0:
            x *= lin(boost)
    # страховка от клиппинга
    if peak_db(x) > -3.3:
        x *= lin(-3.8 - peak_db(x))
    return x


def finish_sfx(x, peak_target_db: float = -4.5, fade_in: float = 0.004,
               fade_out: float = 0.04, hp: float = 35.0, lp=None,
               trim_silence: bool = True):
    """Мастеринг SFX: HPF/LPF, огибающие краёв в ноль, нормализация по пику."""
    x = np.asarray(x, dtype=np.float64)
    if x.ndim == 1:
        x = np.stack([x, x], axis=1)
    x = filter_linear(x, lo=hp, hi=lp, order=2)
    x -= x.mean(axis=0, keepdims=True)
    n = len(x)
    fi = min(int(fade_in * SR), n // 2)
    fo = min(int(fade_out * SR), n // 2)
    if fi > 0:
        x[:fi] *= (0.5 - 0.5 * np.cos(np.linspace(0.0, math.pi, fi)))[:, None]
    if fo > 0:
        env = 0.5 + 0.5 * np.cos(np.linspace(0.0, math.pi, fo))
        x[n - fo:] *= env[:, None]
    if trim_silence:
        # обрезать хвост, где уже тишина (но оставить не меньше 0.12 с)
        a = np.max(np.abs(x), axis=1)
        nz = np.nonzero(a > 0.00025)[0]
        if len(nz):
            end = min(n, max(int(nz[-1]) + int(0.012 * SR), int(0.12 * SR)))
            if end < n:
                x = x[:end]
    p = peak(x)
    if p > 1e-9:
        x = x * (lin(peak_target_db) / p)
    return x


def write_wav(path: str, audio, loop: bool = False):
    """Запись WAV 16-bit PCM stereo 44100 Hz; для петель — чанк smpl (loop forward)."""
    audio = np.asarray(audio, dtype=np.float64)
    if audio.ndim == 1:
        audio = np.stack([audio, audio], axis=1)
    audio = np.clip(audio, -0.999, 0.999)
    pcm = np.round(audio * 32767.0).astype("<i2")
    data = pcm.tobytes()
    frames = len(pcm)
    ch = 2
    block = ch * BITS // 8
    fmt = struct.pack("<HHIIHH", 1, ch, SR, SR * block, block, BITS)
    chunks = [b"fmt " + struct.pack("<I", len(fmt)) + fmt]
    chunks.append(b"data" + struct.pack("<I", len(data)) + data)
    if loop:
        # RIFF smpl: 9 заголовочных DWORD + 1 loop (cue_id, type=0 forward, start, end, fraction, play_count)
        smpl = struct.pack("<9I", 0, 0, int(round(1e9 / SR)), 60, 0, 0, 0, 1, 0)
        smpl += struct.pack("<6I", 0, 0, 0, max(0, frames - 1), 0, 0)
        chunks.append(b"smpl" + struct.pack("<I", len(smpl)) + smpl)
    body = b"WAVE" + b"".join(chunks)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(b"RIFF" + struct.pack("<I", len(body)) + body)
    return path


def read_wav(path: str):
    """Чтение WAV (wave) -> (float stereo (n,2), sr, channels, sampwidth, nframes)."""
    with wave.open(path, "rb") as w:
        ch = w.getnchannels()
        sw = w.getsampwidth()
        sr = w.getframerate()
        nf = w.getnframes()
        raw = w.readframes(nf)
    assert sw == 2, "ожидается 16-bit PCM"
    pcm = np.frombuffer(raw, dtype="<i2").reshape(-1, ch)
    audio = pcm.astype(np.float64) / 32768.0
    if ch == 1:
        audio = np.repeat(audio, 2, axis=1)
    return audio, sr, ch, sw, nf


# ===========================================================================
# ИНСТРУМЕНТЫ (все — оригинальный аддитивный/FM/WT-синтез)
# ===========================================================================
def _raised_cos(n: int, up: bool = True):
    """Полуволна косинуса 0..1 (up) или 1..0 (down) — плавные атака/релиз."""
    if n <= 0:
        return np.zeros(0, dtype=np.float64)
    x = np.linspace(0.0, math.pi, n)
    return (0.5 - 0.5 * np.cos(x)) if up else (0.5 + 0.5 * np.cos(x))


def _edge_fade(x, fade_in: float = 0.0006, fade_out: float = 0.02):
    """Короткие fade на краях сигнала (1-2 мс), чтобы гарантировать ноль на концах."""
    n = len(x)
    fi = min(int(fade_in * SR), n // 2)
    fo = min(int(fade_out * SR), n // 2)
    if fi > 0:
        x[:fi] *= np.linspace(0.0, 1.0, fi)[:, None] if x.ndim == 2 else np.linspace(0.0, 1.0, fi)
    if fo > 0:
        env = _raised_cos(fo, up=False)
        x[n - fo:] *= env[:, None] if x.ndim == 2 else env
    return x


def synth_piano(freq: float, dur: float, vel: float, rng, style: str = "felt",
                pan: float = 0.0):
    """Пианино: аддитивные струны с негармоничностью, двойным распадом,
    «войлочным» ударом молотка и лёгким расстроенным хором из двух струн.

    style: "felt" — мягкое войлочное (меню/город), "clear" — тёплое ясное
    (финал), "muted" — приглушённое, тёмное (театр/напряжение).
    Возвращает (n, 2); пик ~ peak_base * vel^1.2, длина dur + хвост.
    """
    vel = clamp(vel, 0.03, 1.15)
    if style == "felt":
        fc, tau_scale, a_time, rel_tau = 1350.0 + 2350.0 * vel, 1.00, 0.011, 0.26
        hammer, hammer_band, hammer_tau = 0.10, (140.0, 1050.0), 0.014
        tail, kmax, thump_amt, peak_base = 1.55, 14, 0.040, 0.92
    elif style == "clear":
        fc, tau_scale, a_time, rel_tau = 2150.0 + 2850.0 * vel, 0.94, 0.0075, 0.22
        hammer, hammer_band, hammer_tau = 0.070, (200.0, 1700.0), 0.010
        tail, kmax, thump_amt, peak_base = 1.5, 16, 0.025, 1.00
    elif style == "muted":
        fc, tau_scale, a_time, rel_tau = 560.0 + 820.0 * vel, 0.62, 0.013, 0.22
        hammer, hammer_band, hammer_tau = 0.13, (90.0, 560.0), 0.020
        tail, kmax, thump_amt, peak_base = 1.3, 10, 0.065, 0.62
    else:
        raise ValueError("unknown piano style: %s" % style)

    total = dur + tail
    n = max(96, int(round(total * SR)))
    t = np.arange(n, dtype=np.float64) / SR
    base_tau = clamp(2.55 * (220.0 / freq) ** 0.38, 0.8, 4.4) * tau_scale

    env = (1.0 - np.exp(-t / (a_time / 2.4))) * (
        0.70 * np.exp(-t / base_tau) + 0.30 * np.exp(-t / (0.24 * base_tau))
    )
    if dur < total:
        env *= np.where(t > dur, np.exp(-(t - dur) / rel_tau), 1.0)

    # лёгкое «обострение» атаки (струна на старте чуть выше по тону)
    scoop = 0.0009 * 0.04 * (1.0 - np.exp(-t / 0.04))
    t_eff = t + scoop

    K = int(min(kmax, max(1, 0.42 * SR / freq)))
    phases = rng.uniform(0.0, TWO_PI, K)
    voices = ((-0.00072, -0.30), (0.00082, 0.30))
    pgl, pgr = [], []
    for _, vpan in voices:
        a = (clamp(pan + vpan, -1.0, 1.0) + 1.0) * (math.pi / 4.0)
        pgl.append(math.cos(a) * math.sqrt(2.0))
        pgr.append(math.sin(a) * math.sqrt(2.0))

    body = np.zeros((n, 2), dtype=np.float64)
    for k in range(1, K + 1):
        fk = k * freq * math.sqrt(1.0 + 0.00034 * k * k)
        if fk > 0.45 * SR:
            break
        ak = 1.0 / (k ** 1.52)
        if k % 2 == 0:
            ak *= 0.80
        ak *= math.exp(-fk / (fc * 1.30))
        ak *= 0.74 + 0.26 * math.cos(k * 1.12)
        if ak < 2e-4:
            continue
        ek = np.exp(-t * (0.55 * (k - 1) / base_tau))
        amp = ak * ek
        for vi, (ratio, _) in enumerate(voices):
            s = amp * np.sin(TWO_PI * fk * (1.0 + ratio) * t_eff + phases[k - 1] + 0.55 * vi)
            body[:, 0] += s * pgl[vi]
            body[:, 1] += s * pgr[vi]

    bp = peak(body)
    # молоток / войлочный удар
    if hammer > 0.0:
        hn = band_noise(n, rng, hammer_band[0], hammer_band[1], order=2, corr=0.15)
        he = (1.0 - np.exp(-t / 0.0012)) * np.exp(-t / hammer_tau)
        body += hn * (he * bp * hammer * (0.55 + 0.60 * vel))[:, None]
    # низкий «стук» механики
    if thump_amt > 0.0:
        th = np.sin(TWO_PI * 86.0 * t) * (1.0 - np.exp(-t / 0.002)) * np.exp(-t / 0.028)
        body += (th * bp * thump_amt)[:, None]

    _edge_fade(body, 0.0008, 0.03)
    p = peak(body)
    if p > 1e-9:
        body *= (peak_base * (vel ** 1.22)) / p
    return body


def synth_epiano(freq: float, dur: float, vel: float, rng, pan: float = 0.0):
    """Электропиано (родес-подобное): FM + тёплые гармоники + «тин»-атака,
    лёгкое тремоло и два расстроенных голоса. Возвращает (n, 2)."""
    vel = clamp(vel, 0.03, 1.1)
    total = dur + 1.5
    n = max(96, int(round(total * SR)))
    t = np.arange(n, dtype=np.float64) / SR
    base_tau = clamp(2.15 * (220.0 / freq) ** 0.30, 0.9, 3.2)
    env = (1.0 - np.exp(-t / (0.009 / 2.4))) * (
        0.66 * np.exp(-t / base_tau) + 0.34 * np.exp(-t / (0.20 * base_tau))
    )
    env *= np.where(t > dur, np.exp(-(t - dur) / 0.22), 1.0)
    out = np.zeros((n, 2), dtype=np.float64)
    for cents, vpan in ((-2.4, -0.26), (2.6, 0.26)):
        f = freq * 2.0 ** (cents / 1200.0)
        phi = TWO_PI * f * t
        idx = (0.35 + 1.10 * vel) * np.exp(-t / 0.30) + 0.10
        car = np.sin(phi + idx * np.sin(phi + 0.35))
        warm = 0.24 * np.sin(2.0 * phi + 0.6) + 0.09 * np.sin(3.0 * phi + 0.2)
        tine = (0.085 * np.sin(5.01 * phi + 0.4) * np.exp(-t / 0.17) +
                0.040 * np.sin(7.03 * phi + 1.2) * np.exp(-t / 0.10))
        v = (car + warm + tine) * env
        trem = 1.0 + 0.05 * np.sin(TWO_PI * 4.7 * t + (0.0 if vpan < 0 else 1.4))
        out += pan_mono(v * trem, clamp(pan + vpan, -0.9, 0.9))
    # мягкий «клик» клавиши
    bp = peak(out)
    clk = band_noise(n, rng, 900.0, 3200.0, order=2, corr=0.1)[:, 0]
    clk *= (1.0 - np.exp(-t / 0.0008)) * np.exp(-t / 0.004)
    out += pan_mono(clk * bp * 0.035 * (0.5 + 0.6 * vel), pan)
    _edge_fade(out, 0.0008, 0.025)
    p = peak(out)
    if p > 1e-9:
        out *= (0.78 * vel ** 1.2) / p
    return out


def synth_bell(freq: float, vel: float, rng, style: str = "celesta", pan: float = 0.0,
               hi_cut=None):
    """Колокольчик/челеста/дальний городской колокол: негармонические партиалы.

    style: "celesta" — челеста/музыкальная шкатулка; "town" — низкий дальний
    колокол (гул + прайм + терция); "glass" — стеклянный шиммер.
    Возвращает (n, 2) с длинным естественным хвостом.
    """
    vel = clamp(vel, 0.02, 1.1)
    if style == "celesta":
        ratios = [1.0, 2.0, 3.01, 4.08, 5.42, 7.10, 9.20]
        amps = [1.0, 0.42, 0.22, 0.13, 0.075, 0.040, 0.022]
        taus = [1.15, 0.80, 0.52, 0.36, 0.25, 0.17, 0.11]
        a_time, detune, click, click_band = 0.0035, 1.8, 0.10, (1800.0, 6500.0)
        scale = clamp((440.0 / freq) ** 0.28, 0.62, 1.55)
        total = clamp(3.9 * 1.15 * scale, 2.0, 5.4)
        fade_frac, peak_base, vpan = 0.24, 0.62, 0.24
    elif style == "town":
        ratios = [0.5, 1.0, 1.19, 1.5, 2.0, 2.52, 3.0, 4.0, 5.4, 6.82]
        amps = [0.35, 1.0, 0.50, 0.26, 0.46, 0.20, 0.15, 0.09, 0.055, 0.030]
        taus = [3.0, 2.6, 2.0, 1.7, 1.5, 1.1, 0.9, 0.62, 0.44, 0.32]
        a_time, detune, click, click_band = 0.006, 2.4, 0.055, (600.0, 3200.0)
        scale = clamp((220.0 / freq) ** 0.25, 0.65, 1.6)
        total = clamp(2.9 * 3.0 * scale, 4.5, 8.0)
        fade_frac, peak_base, vpan = 0.22, 0.72, 0.14
    elif style == "glass":
        ratios = [1.0, 2.005, 3.02, 4.1, 5.3]
        amps = [1.0, 0.26, 0.12, 0.055, 0.025]
        taus = [1.8, 1.05, 0.62, 0.38, 0.24]
        a_time, detune, click, click_band = 0.020, 1.2, 0.015, (2500.0, 7000.0)
        scale = clamp((660.0 / freq) ** 0.30, 0.70, 1.5)
        total = clamp(3.6 * 1.8 * scale, 2.5, 6.5)
        fade_frac, peak_base, vpan = 0.25, 0.42, 0.30
    else:
        raise ValueError("unknown bell style: %s" % style)

    n = max(128, int(round(total * SR)))
    t = np.arange(n, dtype=np.float64) / SR
    body = np.zeros((n, 2), dtype=np.float64)
    for vi, vp in enumerate((-vpan, vpan)):
        ratio_d = 2.0 ** ((detune if vi else -detune) / 1200.0)
        v = np.zeros(n, dtype=np.float64)
        for idx, (r, a, tau) in enumerate(zip(ratios, amps, taus)):
            fk = freq * r * ratio_d
            if fk > 0.45 * SR:
                continue
            ph = TWO_PI * fk * t + (idx * 1.37 + vi * 0.71 + rng.uniform(0.0, 0.5))
            v += a * np.exp(-t / (tau * scale)) * np.sin(ph)
        body += pan_mono(v, clamp(pan + vp, -0.85, 0.85))
    body *= (1.0 - np.exp(-t / (a_time / 2.4)))[:, None]
    # ударный «щелчок» молоточка/язычка
    if click > 0.0:
        bp = peak(body)
        cn = band_noise(n, rng, click_band[0], click_band[1], order=2, corr=0.15)
        ce = (1.0 - np.exp(-t / 0.0007)) * np.exp(-t / 0.0045)
        body += cn * (ce * bp * click * (0.5 + 0.7 * vel))[:, None]
    fo = min(int(fade_frac * total * SR), n // 2)
    if fo > 0:
        body[n - fo:] *= _raised_cos(fo, up=False)[:, None]
    _edge_fade(body, 0.0008, 0.015)
    p = peak(body)
    if p > 1e-9:
        body *= (peak_base * vel ** 1.1) / p
    if hi_cut:
        body = filter_linear(body, lo=None, hi=hi_cut, order=2)
    return body


def synth_bass(freq: float, dur: float, vel: float, rng, style: str = "sustain",
               pan: float = 0.0):
    """Тёплый бас: синус + низкие гармоники, мягкая атака. style: sustain/pluck/pulse."""
    vel = clamp(vel, 0.03, 1.1)
    if style == "sustain":
        attack, release, decay_tau, sustain = 0.08, 0.55, None, 1.0
        harm = [(1.0, 1.0), (2.0, 0.36), (3.0, 0.13), (4.0, 0.055), (5.0, 0.022)]
        base_peak = 0.55
    elif style == "pluck":
        attack, release, decay_tau, sustain = 0.014, 0.30, 1.05, 0.28
        harm = [(1.0, 1.0), (2.0, 0.34), (3.0, 0.12), (4.0, 0.04)]
        base_peak = 0.55
    elif style == "pulse":
        attack, release, decay_tau, sustain = 0.008, 0.10, 0.22, 0.14
        harm = [(1.0, 1.0), (2.0, 0.44), (3.0, 0.20), (4.0, 0.08), (5.0, 0.035)]
        base_peak = 0.55
    else:
        raise ValueError("unknown bass style: %s" % style)
    total = dur + release + 0.12
    n = max(128, int(round(total * SR)))
    t = np.arange(n, dtype=np.float64) / SR
    env = 1.0 - np.exp(-t / (attack / 2.4))
    if decay_tau:
        env *= sustain + (1.0 - sustain) * np.exp(-t / decay_tau)
    env *= np.where(t > dur, np.exp(-(t - dur) / (release * 0.42)), 1.0)
    s = np.zeros(n, dtype=np.float64)
    for k, a in harm:
        fk = k * freq
        if fk > 0.4 * SR:
            continue
        s += a * np.sin(TWO_PI * fk * t + 0.25 * k * k)
    s = np.tanh(s * 1.10) / 1.10
    s *= env
    _edge_fade(s, 0.0008, 0.03)
    p = peak(s)
    if p > 1e-9:
        s *= (base_peak * vel ** 1.1) / p
    return pan_mono(s, pan)


def synth_pad(freqs, dur: float, rng, vel: float = 1.0, attack: float = 1.15,
              release: float = 1.9, fc: float = 850.0, voices: int = 3,
              detune_cents: float = 7.5, rms_target: float = 0.105,
              pan_spread: float = 0.68, bright: float = 0.5,
              morph_rate: float = 0.085):
    """Тёплый аналоговый пэд: расстроенные band-limited пилы с плавным
    движением фильтра (morph между тёмной и светлой таблицами) и LFO.

    Возвращает (n, 2), RMS ~= rms_target * vel (в пределах аккорда).
    """
    n = int(round((dur + release + 0.05) * SR))
    t = np.arange(n, dtype=np.float64) / SR
    env = np.ones(n, dtype=np.float64)
    na = min(int(attack * SR), n)
    if na > 0:
        env[:na] = _raised_cos(na, True)
    nr = min(int(release * SR), n)
    if nr > 0:
        env[n - nr:] *= _raised_cos(nr, False)
    env[0] = 0.0
    env[-1] = 0.0
    out = np.zeros((n, 2), dtype=np.float64)
    for f in freqs:
        for vi in range(voices):
            if voices > 1:
                c = detune_cents * ((vi - (voices - 1) / 2.0) / ((voices - 1) / 2.0))
            else:
                c = 0.0
            c += rng.uniform(-1.6, 1.6)
            fv = f * 2.0 ** (c / 1200.0)
            dark = table_for(fv, fc * 0.55, tilt=1.05, kind="saw", cap=48)
            lit = table_for(fv, fc * 1.45, tilt=1.05, kind="saw", cap=48)
            ph = rng.random() + fv * t
            mrate = morph_rate * rng.uniform(0.6, 1.4)
            morph = bright + 0.30 * np.sin(TWO_PI * mrate * t + rng.uniform(0.0, TWO_PI))
            morph = np.clip(morph, 0.0, 1.0)
            alfo = 0.80 + 0.20 * np.sin(TWO_PI * rng.uniform(0.04, 0.10) * t + rng.uniform(0.0, TWO_PI))
            v = (wt_read(dark, ph) * (1.0 - morph) + wt_read(lit, ph) * morph) * alfo
            out += pan_mono(v, pan_spread * rng.uniform(-1.0, 1.0))
    out *= env[:, None]
    cur = rms(out)
    if cur > 1e-9:
        out *= (rms_target * vel) / cur
    return out


def synth_strings(freq: float, dur: float, vel: float, rng, attack: float = 0.35,
                  release: float = 0.7, fc: float = 2200.0, voices: int = 5,
                  vibrato: float = 0.003, pan: float = 0.0, tremolo: float = 0.0,
                  trem_rate: float = 9.0, swell: bool = True, rms_target: float = 0.10,
                  bow_noise: float = 0.035, spread: float = 0.72):
    """Струнный ансамбль: band-limited пилы с вибрато, дрейфом, «смычковым»
    шумом, тремоло (для напряжения) и динамической дугой. Возвращает (n, 2)."""
    n = int(round((dur + release + 0.07) * SR))
    t = np.arange(n, dtype=np.float64) / SR
    env = np.ones(n, dtype=np.float64)
    na = min(int(attack * SR), n)
    if na > 0:
        env[:na] = _raised_cos(na, True)
    nr = min(int(release * SR), n)
    if nr > 0:
        env[n - nr:] *= _raised_cos(nr, False)
    env[0] = 0.0
    env[-1] = 0.0
    if swell and dur > 0.6:
        x = np.clip(t / max(dur, 1e-6), 0.0, 1.0)
        dyn = 0.68 + 0.32 * np.sin(math.pi * x) ** 0.9
    else:
        dyn = np.ones(n, dtype=np.float64)
    if tremolo > 0.0:
        trem = (1.0 - tremolo) + tremolo * (
            0.5 + 0.5 * np.sin(TWO_PI * trem_rate * t + rng.uniform(0.0, TWO_PI))
        )
    else:
        trem = 1.0
    env = env * dyn * trem

    out = np.zeros((n, 2), dtype=np.float64)
    if voices > 1:
        det = np.linspace(-1.0, 1.0, voices) * 7.5
    else:
        det = np.zeros(1)
    for vi in range(voices):
        cents = det[vi] + rng.uniform(-1.2, 1.2)
        fv = freq * 2.0 ** (cents / 1200.0)
        dark = table_for(fv, fc * 0.55, tilt=1.0, kind="saw", cap=48)
        lit = table_for(fv, fc * 1.15, tilt=1.0, kind="saw", cap=48)
        rate = rng.uniform(4.6, 5.7)
        vph = rng.uniform(0.0, TWO_PI)
        vd = vibrato * rng.uniform(0.75, 1.25)
        ramp = np.clip((t - 0.22) / 0.42, 0.0, 1.0)
        f = fv * (1.0 + vd * ramp * np.sin(TWO_PI * rate * t + vph))
        f *= 1.0 + 0.0009 * np.sin(TWO_PI * 0.09 * t + vph * 0.5)
        ph = rng.random() + np.cumsum(f) / SR
        mrate = rng.uniform(0.05, 0.12)
        morph = np.clip(0.35 + 0.35 * vel + 0.22 * np.sin(TWO_PI * mrate * t + rng.uniform(0.0, TWO_PI)), 0.0, 1.0)
        v = wt_read(dark, ph) * (1.0 - morph) + wt_read(lit, ph) * morph
        if voices > 1:
            panv = pan + spread * (-1.0 + 2.0 * vi / (voices - 1))
        else:
            panv = pan
        out += pan_mono(v * rng.uniform(0.82, 1.12), clamp(panv, -0.92, 0.92))
    out *= env[:, None]
    cur = rms(out)
    if cur > 1e-9:
        out *= (rms_target * (0.45 + 0.55 * vel)) / cur
    if bow_noise > 0.0:
        bn = band_noise(n, rng, 750.0, 3600.0, order=2, corr=0.25)
        r = rms(out)
        bn *= (env * r * bow_noise * 1.6)[:, None]
        out += bn
    _edge_fade(out, 0.003, 0.04)
    return out


def synth_thump(freq: float = 58.0, dur: float = 0.32, vel: float = 1.0, rng=None,
                click: float = 0.10, body: float = 0.22, pan: float = 0.0):
    """Мягкий низкий «пульс» (приглушённый удар/сердцебиение), без резкой атаки."""
    n = max(64, int(round(dur * SR)))
    t = np.arange(n, dtype=np.float64) / SR
    f = freq * (1.0 + 0.42 * np.exp(-t / 0.035))
    phase = np.cumsum(f) / SR
    s = np.sin(TWO_PI * phase) + body * np.sin(2.0 * TWO_PI * phase + 0.4)
    env = (1.0 - np.exp(-t / 0.0045)) * np.exp(-t / (dur * 0.34))
    s *= env
    if rng is not None and click > 0.0:
        cn = band_noise(n, rng, 90.0, 650.0, order=2, corr=0.1)[:, 0]
        cn *= (1.0 - np.exp(-t / 0.002)) * np.exp(-t / 0.009)
        s += cn * click
    s = filter_linear(s, lo=30.0, hi=320.0, order=2)
    _edge_fade(s, 0.0008, 0.02)
    p = peak(s)
    if p > 1e-9:
        s *= vel / p
    return pan_mono(s, pan)


def synth_tick(rng, base: float = 1450.0, dur: float = 0.14, vel: float = 1.0):
    """Тихий «часовой» тик: короткий деревянно-стеклянный щелчок с хвостиком."""
    n = int(round(dur * SR))
    t = np.arange(n, dtype=np.float64) / SR
    s = (0.55 * np.sin(TWO_PI * base * t) * np.exp(-t / 0.0065) +
         0.30 * np.sin(TWO_PI * base * 1.62 * t + 0.4) * np.exp(-t / 0.0036) +
         0.16 * np.sin(TWO_PI * base * 0.51 * t + 1.1) * np.exp(-t / 0.012))
    Ln, _ = band_noise_pair(n, rng, base * 1.3, base * 3.4, order=2, corr=0.1)
    s += Ln * (1.0 - np.exp(-t / 0.0008)) * np.exp(-t / 0.0035) * 0.55
    s = filter_linear(s, lo=250.0, hi=6500.0, order=2)
    _edge_fade(s, 0.0006, 0.02)
    p = peak(s)
    if p > 1e-9:
        s *= vel / p
    return pan_mono(s, 0.0)


def synth_creak(dur: float, rng, base_freq: float = 95.0, rate: float = 28.0,
                style: str = "board", pan: float = 0.0):
    """Скрип дерева (половица/дверь): stick-slip пульсация + гармонический
    «скрип» + трение (шум) + низкий грохот; для двери — финальный глухой стук.
    Возвращает (n, 2) с пиком 1.0 (дальше масштабируется в миксе).
    """
    n = max(256, int(round(dur * SR)))
    t = np.arange(n, dtype=np.float64) / SR
    u = t / max(dur, 1e-6)

    # медленно «гуляющая» высота скрипа
    f0 = base_freq * (1.0 + 0.20 * np.sin(TWO_PI * 0.55 * t + rng.uniform(0.0, TWO_PI)) +
                      0.08 * np.sin(TWO_PI * 1.9 * t + rng.uniform(0.0, TWO_PI)))
    f0 *= 1.0 + 0.10 * u
    phase0 = np.cumsum(f0) / SR

    # частота проскальзываний (stick-slip)
    rr = rate * (1.0 + 0.26 * np.sin(TWO_PI * 0.8 * t + rng.uniform(0.0, TWO_PI)) +
                 0.11 * np.sin(TWO_PI * 2.1 * t + rng.uniform(0.0, TWO_PI)))
    rr = np.clip(rr, rate * 0.35, rate * 1.8)
    pr = np.cumsum(rr) / SR
    pulse = 0.16 + 0.84 * np.clip(np.sin(TWO_PI * pr), 0.0, 1.0) ** 1.5
    pulse *= 0.70 + 0.30 * np.sin(TWO_PI * rng.uniform(1.4, 2.6) * t + rng.uniform(0.0, TWO_PI))

    # гармонический скрип (пила с акцентом на 2-5 гармониках)
    K = 12
    harm = np.zeros(n, dtype=np.float64)
    for k in range(1, K + 1):
        ak = 1.0 / (k ** 1.35)
        ak *= 1.0 + 0.40 * math.exp(-((k - 3.2) / 1.8) ** 2)
        harm += ak * np.sin(TWO_PI * k * phase0 + 0.33 * k * k + 0.15 * rng.uniform(0.0, 1.0))

    # трение: шум 380..1700 Гц, промодулированный пульсацией
    Ln, Rn = band_noise_pair(n, rng, 360.0, 1750.0, order=2, corr=0.45)
    friction = np.stack([Ln, Rn], axis=1)

    # общая огибающая: мягкий вход, пик в середине, сход
    if style == "door":
        env = (1.0 - np.exp(-t / (0.16 * dur))) * np.clip((dur - t) / (0.32 * dur), 0.0, 1.0) ** 1.25
        env *= 0.55 + 0.45 * np.sin(math.pi * u) ** 1.3
    else:
        env = (1.0 - np.exp(-t / (0.09 * dur))) * np.clip((dur - t) / (0.34 * dur), 0.0, 1.0) ** 1.35
        env *= 0.50 + 0.50 * np.sin(math.pi * u) ** 1.2

    h = filter_linear(harm * pulse * env, lo=180.0, hi=2800.0, order=2)
    fr = filter_linear(friction * (pulse * env)[:, None], lo=240.0, hi=3400.0, order=2)
    groan = np.sin(TWO_PI * 0.52 * phase0 + 0.7) * env
    groan = filter_linear(groan, lo=55.0, hi=260.0, order=2)

    out = pan_mono(h * 0.95 + groan * 0.62, pan) + fr * 0.78

    if style == "board":
        # короткий глухой «стук» половицы в начале
        th = np.sin(TWO_PI * 88.0 * t) * (1.0 - np.exp(-t / 0.004)) * np.exp(-t / 0.035)
        th = filter_linear(th, lo=40.0, hi=260.0, order=2)
        out += pan_mono(th * 0.55, pan)
    else:
        # дверь: глухой стук в конце (полотно/косяк)
        ts = max(0.0, dur - 0.18)
        th = np.zeros(n, dtype=np.float64)
        i0 = int(ts * SR)
        tt = np.arange(n - i0, dtype=np.float64) / SR
        th[i0:] = np.sin(TWO_PI * 62.0 * tt * (1.0 + 0.35 * np.exp(-tt / 0.04))) * \
            (1.0 - np.exp(-tt / 0.005)) * np.exp(-tt / 0.075)
        th = filter_linear(th, lo=35.0, hi=300.0, order=2)
        out += pan_mono(th * 0.75, pan)

    _edge_fade(out, 0.003, 0.04)
    p = peak(out)
    if p > 1e-9:
        out /= p
    return out


# ===========================================================================
# ВЕТЕР, СНЕГ, ДАЛЬНИЙ ГУЛ (периодические подложки)
# ===========================================================================
def _snow_grain(out, rng, t0: float, lo: float, hi: float, gain: float,
                pan_spread: float, dur_range, corr: float = 0.35):
    """Один короткий «кристаллик» снега: ВЧ-шум с быстрой атакой и спадом."""
    n = len(out)
    dur = rng.uniform(*dur_range)
    m = max(32, int(dur * SR))
    nz = band_noise(m, rng, lo * rng.uniform(0.72, 1.28), hi, order=2, corr=corr)
    tt = np.arange(m, dtype=np.float64) / SR
    a_tau = rng.uniform(0.0018, 0.009)
    tau = dur * rng.uniform(0.16, 0.34)
    env = (1.0 - np.exp(-tt / a_tau)) * np.exp(-tt / tau)
    env *= np.clip((dur - tt) / (0.22 * dur), 0.0, 1.0)
    amp = gain * rng.uniform(0.28, 1.0)
    sig = nz * (env * amp)[:, None]
    p = peak(sig)
    if p > 1e-9:
        sig /= p
    sig = pan_stereo(sig, rng.uniform(-pan_spread, pan_spread))
    add_wrapped(out, sig, int((t0 % (n / SR)) * SR))


def snow_grains(n: int, rng, count: int = 40, gain: float = 0.10, lo: float = 2400.0,
                hi: float = 8000.0, pan_spread: float = 0.9, cluster_prob: float = 0.30,
                dur_range=(0.025, 0.12)):
    """«Шорох снега»: count зернистых всплесков, часть — кластерами по 2-4.
    Возвращает периодический (n, 2) буфер."""
    n = int(n)
    out = np.zeros((n, 2), dtype=np.float64)
    L = n / SR
    count = max(1, int(count))
    for _ in range(count):
        t0 = rng.uniform(0.0, L)
        _snow_grain(out, rng, t0, lo, hi, gain, pan_spread, dur_range)
        if rng.random() < cluster_prob:
            tt = t0
            for _ in range(int(rng.integers(1, 4))):
                tt += rng.uniform(0.018, 0.095)
                _snow_grain(out, rng, tt, lo, hi, gain * rng.uniform(0.45, 0.9),
                            pan_spread, (0.015, 0.07))
    return out


def make_wind(n: int, rng, rumble: float = 1.0, body: float = 1.0, hiss: float = 0.6,
              moan: float = 0.5, hum: float = 0.35, snow: float = 0.0,
              snow_count: int = 36, snow_gain: float = 0.10, gust_sharp: float = 1.0):
    """Периодический зимний ветер: несколько полос шума с медленными порывами,
    «завывания» (узкие полосы), дальний гул (квантизованные синусы) и шорох снега.

    Возвращает (n, 2), сырой RMS ~0.2..0.35. Все LFO — целое число циклов
    на петлю, поэтому результат бесшовно периодичен.
    """
    n = int(n)
    out = np.zeros((n, 2), dtype=np.float64)

    def add_band(lo, hi, gain, order=2, corr=0.6, cycles=(1, 2, 3),
                 depths=(0.30, 0.20, 0.12), base=0.34, sh=1.7):
        if gain <= 0.0:
            return
        Lc, Rc = band_noise_pair(n, rng, lo, hi, order=order, corr=corr)
        env = slow_env(n, rng, cycles=cycles, depths=depths, base=base, sharp=sh * gust_sharp)
        out[:, 0] += Lc * env * gain
        out[:, 1] += Rc * env * gain

    # низкий рокот / корпус ветра / шорох / воздух
    add_band(32.0, 95.0, 0.55 * rumble, 2, 0.82, (1, 2, 4), (0.28, 0.18, 0.10), 0.42, 1.5)
    add_band(70.0, 240.0, 0.50 * body, 2, 0.70, (1, 3, 5), (0.30, 0.22, 0.12), 0.36, 1.8)
    add_band(220.0, 720.0, 0.34 * body, 2, 0.55, (2, 3, 5), (0.32, 0.20, 0.12), 0.30, 2.0)
    add_band(600.0, 1700.0, 0.14 * hiss, 2, 0.45, (1, 2, 4), (0.30, 0.22, 0.12), 0.28, 2.2)
    add_band(2000.0, 7500.0, 0.085 * hiss, 2, 0.35, (2, 3, 4), (0.35, 0.22, 0.14), 0.22, 2.4)
    # «завывания» — узкие полосы, каждая со своим порывом
    if moan > 0.0:
        for lo, hi, g, cyc, dep in (
            (230.0, 310.0, 0.16, (1, 2), (0.42, 0.28)),
            (330.0, 430.0, 0.20, (2, 3), (0.42, 0.28)),
            (450.0, 580.0, 0.12, (1, 3), (0.42, 0.28)),
            (620.0, 820.0, 0.055, (2, 4), (0.45, 0.25)),
        ):
            add_band(lo, hi, g * moan, 3, 0.5, cyc, dep, 0.18, 2.6)
    # дальний гул: частоты кратны 1/длительность петли
    if hum > 0.0:
        L = n / SR
        t = np.arange(n, dtype=np.float64) / SR
        u = np.arange(n, dtype=np.float64) / n
        for f, a, ph in ((55.0, 1.0, 0.0), (55.18, 0.62, 1.3), (82.5, 0.50, 2.1),
                         (110.0, 0.44, 0.6), (164.8, 0.18, 3.0)):
            k = max(1, int(round(f * L)))
            fq = k / L
            lfo = 0.70 + 0.18 * np.sin(TWO_PI * 2 * u + ph) + 0.12 * np.sin(TWO_PI * 5 * u + 2.0 * ph)
            s = np.sin(TWO_PI * fq * t + ph) * lfo
            out[:, 0] += a * hum * 0.20 * s
            out[:, 1] += a * hum * 0.20 * s
    # снег
    if snow > 0.0:
        out += snow_grains(n, rng, count=snow_count, gain=snow * snow_gain)
    return out


# === APPEND ===
