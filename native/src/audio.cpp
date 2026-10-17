#include "audio.hpp"
#include "textures.hpp"
#include <godot_cpp/classes/time.hpp>
#include <godot_cpp/classes/resource_loader.hpp>
#include "human.hpp"
#include "human.hpp"
#include <godot_cpp/core/class_db.hpp>
#include <algorithm>
#include <chrono>
#include <cmath>

namespace lastbell {
using namespace godot;
namespace {
constexpr int rate = 32000;
constexpr double tau = 6.283185307179586;
using Buffer = std::vector<float>;
enum Wave { SINE, SOFT_SQUARE, NOISE, SUPERSAW, TRIANGLE, FM_BELL, HAT, PULSE };

double midi(double note) { return 440.0 * std::pow(2.0, (note - 69.0) / 12.0); }

struct Note {
    double start = 0, duration = 0.2, hz = 440, end_hz = -1, gain = 0.3, decay = 8;
    Wave wave = SINE; double attack = 0.004, cutoff = 0, cutoff_end = -1, vibrato = 0, release = 0.02;
};

uint32_t xorshift(uint32_t &s) { s ^= s << 13; s ^= s >> 17; s ^= s << 5; return s; }
double white(uint32_t &s) { return double(xorshift(s)) / UINT32_MAX * 2.0 - 1.0; }

// Renders one note into a buffer. `wrap` writes past the end back to the start so looping
// music has no seam where a note or tail would otherwise be cut.
void render(Buffer &b, const Note &n, bool wrap = false) {
    const int first = int(n.start * rate), count = int(n.duration * rate);
    const double end_hz = n.end_hz < 0 ? n.hz : n.end_hz;
    const double cut_end = n.cutoff_end < 0 ? n.cutoff : n.cutoff_end;
    double phase[3] = {0, 0.31, 0.67}, mod = 0, lp = 0, hp = 0;
    uint32_t seed = 0x12345u + uint32_t(first * 37 + int(n.hz * 3));
    const int release = std::max(1, int(n.release * rate));
    for (int i = 0; i < count; ++i) {
        int at = first + i;
        if (at >= int(b.size())) { if (!wrap) break; at %= int(b.size()); }
        const double t = double(i) / rate, k = double(i) / std::max(1, count);
        double hz = n.hz + (end_hz - n.hz) * k;
        if (n.vibrato > 0) hz *= 1.0 + n.vibrato * std::sin(tau * 5.5 * t) * std::min(1.0, t * 4.0);
        double s = 0;
        switch (n.wave) {
        case SINE: phase[0] += hz / rate; s = std::sin(tau * phase[0]); break;
        case SOFT_SQUARE:
            phase[0] += hz / rate;
            s = (std::sin(tau * phase[0]) + 0.3 * std::sin(tau * phase[0] * 3) + 0.12 * std::sin(tau * phase[0] * 5)) / 1.42; break;
        case TRIANGLE: { phase[0] += hz / rate; double f = phase[0] - std::floor(phase[0]); s = 4.0 * std::abs(f - 0.5) - 1.0; } break;
        case PULSE: { phase[0] += hz / rate; double f = phase[0] - std::floor(phase[0]); s = f < 0.32 ? 0.8 : -0.8; } break;
        case SUPERSAW: {
            const double detune[3] = {1.0, 1.0062, 0.9941};
            for (int v = 0; v < 3; ++v) { phase[v] += hz * detune[v] / rate; double f = phase[v] - std::floor(phase[v]); s += (2.0 * f - 1.0) / 3.0; }
        } break;
        case FM_BELL: {
            phase[0] += hz / rate; mod += hz * 3.5 / rate;
            double index = 2.4 * std::exp(-t * 3.0);
            s = std::sin(tau * phase[0] + index * std::sin(tau * mod));
        } break;
        case NOISE: case HAT: s = white(seed); break;
        }
        // One-pole low-pass (optionally swept); HAT is a high-passed noise.
        double cutoff = n.cutoff + (cut_end - n.cutoff) * k;
        if (n.wave == NOISE && cutoff <= 0) cutoff = std::clamp(hz, 60.0, 14000.0);
        if (cutoff > 0) { double a = 1.0 - std::exp(-tau * cutoff / rate); lp += a * (s - lp); s = lp; }
        if (n.wave == HAT) { double a = 1.0 - std::exp(-tau * 6500.0 / rate); hp += a * (s - hp); s = (s - hp) * 1.3; }
        double env = std::min(1.0, t / std::max(n.attack, 1e-4)) * std::exp(-t * n.decay);
        if (count - i < release) env *= double(count - i) / release;
        b[at] += float(s * n.gain * env);
    }
}

void note(Buffer &b, double start, double duration, double hz, double gain, double decay, Wave wave,
          double attack = 0.004, double cutoff = 0, bool wrap = false, double end_hz = -1) {
    Note n; n.start = start; n.duration = duration; n.hz = hz; n.end_hz = end_hz; n.gain = gain;
    n.decay = decay; n.wave = wave; n.attack = attack; n.cutoff = cutoff;
    render(b, n, wrap);
}

// Schroeder reverb rendered over two passes of the buffer so loop tails wrap seamlessly.
void reverb(Buffer &b, double wet, double room, bool loop) {
    const int combs[4] = {1557, 1617, 1491, 1422}, alls[2] = {556, 341};
    const double scale = rate / 44100.0;
    std::vector<Buffer> comb(4); std::vector<int> ci(4, 0); std::vector<double> store(4, 0);
    for (int i = 0; i < 4; ++i) comb[i].assign(std::max(1, int(combs[i] * scale)), 0.0f);
    std::vector<Buffer> all(2); std::vector<int> ai(2, 0);
    for (int i = 0; i < 2; ++i) all[i].assign(std::max(1, int(alls[i] * scale)), 0.0f);
    Buffer out(b.size(), 0.0f);
    const int passes = loop ? 2 : 1;
    for (int pass = 0; pass < passes; ++pass) for (size_t n = 0; n < b.size(); ++n) {
        double input = b[n] * 0.3, acc = 0;
        for (int c = 0; c < 4; ++c) {
            float &cell = comb[c][ci[c]];
            store[c] = cell * 0.62 + store[c] * 0.38;
            acc += cell; cell = float(input + store[c] * room);
            ci[c] = (ci[c] + 1) % int(comb[c].size());
        }
        for (int c = 0; c < 2; ++c) {
            float &cell = all[c][ai[c]];
            double delayed = cell; cell = float(acc + delayed * 0.5); acc = delayed - acc * 0.5;
            ai[c] = (ai[c] + 1) % int(all[c].size());
        }
        if (pass == passes - 1) out[n] = float(acc);
    }
    for (size_t n = 0; n < b.size(); ++n) b[n] += float(out[n] * wet);
}

void soft_clip(Buffer &b, double drive) { for (auto &s : b) s = float(std::tanh(s * drive) / std::tanh(drive)); }

// ----------------------------------------------------------------- drums ---
void kick(Buffer &b, double at, double gain, bool wrap) {
    Note n; n.start = at; n.duration = 0.32; n.hz = 160; n.end_hz = 42; n.gain = gain; n.decay = 11; n.attack = 0.001;
    render(b, n, wrap);
    note(b, at, 0.012, 3000, gain * 0.25, 120, NOISE, 0.0005, 0, wrap);
}
void snare(Buffer &b, double at, double gain, bool wrap) {
    note(b, at, 0.2, 5200, gain * 0.55, 22, NOISE, 0.001, 0, wrap);
    note(b, at, 0.12, 205, gain * 0.35, 30, SINE, 0.001, 0, wrap, 170);
    note(b, at + 0.012, 0.16, 2600, gain * 0.25, 26, NOISE, 0.001, 0, wrap);
}
void hat(Buffer &b, double at, double gain, double length, bool wrap) { note(b, at, length, 9000, gain, 60, HAT, 0.0008, 0, wrap); }

// ------------------------------------------------------------------ music --
Buffer menu_track() {
    const double bpm = 96, beat = 60.0 / bpm;
    Buffer b(size_t(16 * 4 * beat * rate)), pads(b.size());
    const int chords[4][4] = {{48, 55, 59, 64}, {45, 52, 55, 60}, {41, 48, 52, 57}, {43, 50, 55, 59}};
    const int arp[8] = {0, 2, 1, 3, 2, 1, 3, 2};
    for (int bar = 0; bar < 16; ++bar) {
        const double origin = bar * 4 * beat;
        const auto chord = chords[(bar / 2) % 4];
        for (int v = 0; v < 4; ++v) {
            Note n; n.start = origin; n.duration = beat * 4.1; n.hz = midi(chord[v]); n.gain = 0.05; n.decay = 0.35;
            n.wave = SUPERSAW; n.attack = 0.35; n.cutoff = 900; n.cutoff_end = 1500; n.release = 0.3;
            render(pads, n, true);
        }
        note(b, origin, beat * 1.9, midi(chord[0] - 12), 0.22, 1.6, TRIANGLE, 0.01, 600, true);
        note(b, origin + beat * 2.5, beat * 1.4, midi(chord[0] - 12), 0.16, 2.0, TRIANGLE, 0.01, 600, true);
        for (int s = 0; s < 8; ++s) {
            int pitch = chord[arp[s]] + 12 + (bar % 4 == 3 && s >= 6 ? 12 : 0);
            if (bar >= 4 || s % 2 == 0) note(b, origin + s * beat * 0.5, beat * 0.55, midi(pitch), 0.075, 7, TRIANGLE, 0.003, 3200, true);
        }
        if (bar >= 2) for (int s = 0; s < 4; ++s) {
            if (s == 0 || s == 2) kick(b, origin + s * beat, 0.22, true);
            if (s == 1 || s == 3) note(b, origin + s * beat, 0.09, 6000, 0.05, 40, NOISE, 0.002, 0, true);
            hat(b, origin + s * beat + beat * 0.5, 0.035, 0.05, true);
        }
    }
    reverb(pads, 0.6, 0.82, true);
    for (size_t i = 0; i < b.size(); ++i) b[i] += pads[i];
    Buffer wet = b; reverb(wet, 0.22, 0.75, true);
    soft_clip(wet, 1.4);
    return wet;
}

// Match track stems. 0: groove (pads, bass, light hats) 1: drums 2: melody 3: intensity.
std::vector<Buffer> match_stems() {
    const double bpm = 128, beat = 60.0 / bpm;
    const size_t length = size_t(16 * 4 * beat * rate);
    std::vector<Buffer> stems(4, Buffer(length));
    Buffer pads(length);
    // A section (bars 0-7) and a lifted B section (bars 8-15).
    const int chords[8][4] = {{48, 55, 59, 64}, {45, 52, 55, 60}, {41, 48, 53, 57}, {43, 50, 55, 59},
                              {41, 48, 53, 57}, {43, 50, 55, 59}, {40, 47, 52, 55}, {45, 52, 57, 60}};
    const int lead[8][8] = {{76, -1, 79, 76, 74, -1, 72, -1}, {72, -1, 76, -1, 79, 76, 74, -1},
                            {77, -1, 76, 72, 69, -1, 72, -1}, {74, 71, 67, -1, 71, 74, 79, -1},
                            {81, -1, 79, 77, 76, -1, 77, 79}, {79, -1, 74, -1, 71, 74, 79, 83},
                            {83, 81, 79, -1, 76, -1, 79, 81}, {81, -1, 76, -1, 72, 76, 81, -1}};
    for (int bar = 0; bar < 16; ++bar) {
        const double origin = bar * 4 * beat;
        const int section = bar / 8, slot = section * 4 + (bar / 2) % 4;
        const auto chord = chords[slot];
        for (int v = 0; v < 4; ++v) {
            Note n; n.start = origin; n.duration = beat * 4.05; n.hz = midi(chord[v]); n.gain = 0.045; n.decay = 0.4;
            n.wave = SUPERSAW; n.attack = 0.08; n.cutoff = section ? 1700 : 1200; n.release = 0.2;
            render(pads, n, true);
        }
        // Driving octave bass on the off-beats.
        for (int e = 0; e < 8; ++e) {
            int pitch = chord[0] - 12 + (e % 2 ? 12 : 0);
            Note n; n.start = origin + e * beat * 0.5; n.duration = beat * 0.46; n.hz = midi(pitch); n.gain = e % 2 ? 0.16 : 0.22;
            n.decay = 6; n.wave = SUPERSAW; n.attack = 0.003; n.cutoff = 700; n.cutoff_end = 280;
            render(stems[0], n, true);
        }
        for (int s = 0; s < 4; ++s) hat(stems[0], origin + s * beat + beat * 0.5, 0.04, 0.05, true);
        // Drums.
        for (int s = 0; s < 4; ++s) {
            kick(stems[1], origin + s * beat, 0.62, true);
            if (s % 2 == 1) snare(stems[1], origin + s * beat, 0.42, true);
        }
        for (int h = 0; h < 16; ++h) hat(stems[1], origin + h * beat * 0.25, h % 2 ? 0.035 : 0.06, h % 4 == 2 ? 0.12 : 0.04, true);
        if (bar % 4 == 3) for (int f = 0; f < 4; ++f) snare(stems[1], origin + 3 * beat + f * beat * 0.25, 0.18 + f * 0.05, true);
        // Melody and a counter-arp.
        for (int s = 0; s < 8; ++s) {
            int pitch = lead[slot][s];
            if (pitch >= 0) {
                Note n; n.start = origin + s * beat * 0.5; n.duration = beat * 0.72; n.hz = midi(pitch); n.gain = 0.11;
                n.decay = 4.5; n.wave = PULSE; n.attack = 0.006; n.cutoff = 3800; n.cutoff_end = 2200; n.vibrato = 0.004;
                render(stems[2], n, true);
            }
            note(stems[2], origin + s * beat * 0.5 + beat * 0.25, beat * 0.3, midi(chord[(s + 1) % 4] + 24), 0.035, 12, TRIANGLE, 0.002, 5000, true);
        }
        // Intensity: 16th stabs, ride and a riser into every 4th bar.
        for (int s = 0; s < 16; ++s) if (s % 4 != 0) note(stems[3], origin + s * beat * 0.25, beat * 0.18, midi(chord[s % 4] + 12), 0.05, 18, SUPERSAW, 0.002, 2600, true);
        for (int s = 0; s < 8; ++s) note(stems[3], origin + s * beat * 0.5, 0.25, 7000, 0.03, 12, HAT, 0.001, 0, true);
        if (bar % 4 == 3) { Note n; n.start = origin; n.duration = beat * 4; n.hz = 400; n.end_hz = 2400; n.gain = 0.06; n.decay = 0; n.wave = NOISE;
            n.attack = beat * 3.5; n.cutoff = 500; n.cutoff_end = 7000; render(stems[3], n, true); }
    }
    reverb(pads, 0.5, 0.8, true);
    for (size_t i = 0; i < length; ++i) stems[0][i] += pads[i];
    reverb(stems[2], 0.3, 0.74, true);
    reverb(stems[3], 0.18, 0.7, true);
    return stems;
}

// -------------------------------------------------------------------- SFX --
Buffer sized(double seconds) { return Buffer(size_t(seconds * rate)); }
Buffer arp(std::initializer_list<int> notes, double step, double tail, double gain = 0.3) {
    Buffer b = sized(notes.size() * step + tail + 0.05);
    int i = 0;
    for (int pitch : notes) {
        double at = i++ * step;
        note(b, at, step + tail, midi(pitch), gain, 7, TRIANGLE, 0.002, 6500);
        note(b, at, step + tail * 0.6, midi(pitch + 12), gain * 0.35, 10, SINE, 0.002);
    }
    reverb(b, 0.25, 0.6, false);
    return b;
}
}

LastBellAudio::Bank LastBellAudio::render_bank() {
    Bank bank;
    auto &c = bank.cues;
    c["coin"] = arp({88, 95}, 0.055, 0.2, 0.32);
    note(c["coin"], 0, 0.25, 9000, 0.05, 14, HAT, 0.001);
    c["coin_big"] = arp({84, 88, 91, 96}, 0.05, 0.3);
    c["score"] = arp({76, 83, 88}, 0.07, 0.3);
    c["green"] = arp({72, 76, 79, 84}, 0.06, 0.3, 0.34);
    c["finish"] = arp({72, 76, 79, 84, 88}, 0.12, 0.9);
    c["buy"] = arp({84, 88, 91, 96, 100}, 0.05, 0.35);
    c["level_up"] = arp({72, 76, 79, 84, 79, 84, 88}, 0.07, 0.5);
    c["rank_up"] = arp({67, 72, 76, 79, 84, 91}, 0.09, 0.8);
    c["rank_down"] = arp({72, 67, 64}, 0.14, 0.4);
    c["reveal_rare"] = arp({79, 83, 86}, 0.08, 0.5);
    c["reveal_epic"] = arp({76, 80, 83, 88}, 0.08, 0.7);
    c["reveal_legendary"] = arp({72, 76, 79, 84, 88, 91, 96}, 0.08, 1.1);
    c["box_open"] = arp({72, 76, 79, 84, 88}, 0.06, 0.8);
    c["milestone"] = arp({79, 84, 91}, 0.09, 0.5);
    { Buffer b = sized(0.16); note(b, 0, 0.14, 1760, 0.32, 18, TRIANGLE, 0.002); c["countdown"] = b; }
    { Buffer b = sized(0.4); note(b, 0, 0.36, midi(93), 0.32, 6, TRIANGLE, 0.002); note(b, 0, 0.36, midi(81), 0.22, 6, SUPERSAW, 0.002, 4000); c["go"] = b; }
    { Buffer b = sized(0.3); note(b, 0, 0.11, 880, 0.3, 10, PULSE, 0.002, 3000); note(b, 0.15, 0.11, 880, 0.3, 10, PULSE, 0.002, 3000); c["warning"] = b; }
    { Buffer b = sized(0.06); note(b, 0, 0.05, 1400, 0.28, 50, TRIANGLE, 0.001, 0, false, 1000); c["click"] = b; }
    { Buffer b = sized(0.1); note(b, 0, 0.09, 760, 0.28, 30, TRIANGLE, 0.001, 0, false, 420); c["back"] = b; }
    { Buffer b = sized(0.05); note(b, 0, 0.04, 1500, 0.22, 60, SINE, 0.001); c["tick"] = b; }
    { Buffer b = sized(0.25); note(b, 0, 0.24, 190, 0.8, 16, SINE, 0.001, 0, false, 55); note(b, 0, 0.05, 3500, 0.35, 70, NOISE, 0.0005); c["hit"] = b; }
    { Buffer b = sized(0.42); note(b, 0, 0.4, 300, 0.32, 5, SUPERSAW, 0.003, 1800, false, 140); note(b, 0, 0.4, 150, 0.3, 6, SINE, 0.003, 0, false, 70); c["penalty"] = b; }
    { Buffer b = sized(0.5); note(b, 0, 0.45, 220, 0.24, 3, PULSE, 0.003, 2200); note(b, 0, 0.45, 233, 0.24, 3, PULSE, 0.003, 2200); c["red"] = b; }
    { Buffer b = sized(0.36); Note n; n.duration = 0.34; n.hz = 600; n.end_hz = 300; n.gain = 0.55; n.decay = 7; n.wave = NOISE; n.cutoff = 600; n.cutoff_end = 6500; n.attack = 0.02; render(b, n); c["dash"] = b; }
    { Buffer b = sized(0.42); Note n; n.duration = 0.4; n.hz = 180; n.end_hz = 760; n.gain = 0.42; n.decay = 5; n.wave = SINE; n.vibrato = 0.08; render(b, n); c["pogo"] = b; }
    { Buffer b = sized(0.16); note(b, 0, 0.15, 290, 0.26, 12, TRIANGLE, 0.002, 0, false, 600); note(b, 0, 0.05, 2400, 0.06, 60, NOISE, 0.001); c["jump"] = b; }
    { Buffer b = sized(0.2); note(b, 0, 0.18, 120, 0.5, 18, SINE, 0.001, 0, false, 48); note(b, 0, 0.12, 900, 0.18, 30, NOISE, 0.001); c["land"] = b; }
    { Buffer b = sized(0.07); note(b, 0, 0.06, 1400, 0.3, 55, NOISE, 0.001); note(b, 0, 0.04, 140, 0.15, 60, SINE, 0.001, 0, false, 90); c["step"] = b; }
    { Buffer b = sized(0.8); note(b, 0, 0.75, 95, 0.9, 5, SINE, 0.001, 0, false, 30); Note n; n.duration = 0.6; n.hz = 300; n.gain = 0.4; n.decay = 6; n.wave = NOISE; n.cutoff = 900; n.cutoff_end = 120; render(b, n); reverb(b, 0.3, 0.7, false); c["stomp"] = b; }
    { Buffer b = sized(0.9); for (int p : {76, 83, 88}) note(b, 0, 0.85, midi(p), 0.16, 3, FM_BELL, 0.02); reverb(b, 0.4, 0.75, false); c["shield"] = b; }
    { Buffer b = sized(0.6); Note n; n.duration = 0.55; n.hz = 330; n.end_hz = 520; n.gain = 0.3; n.decay = 3; n.wave = SOFT_SQUARE; n.vibrato = 0.06; n.cutoff = 2000; render(b, n); c["magnet"] = b; }
    { Buffer b = sized(0.45); note(b, 0, 0.42, 880, 0.22, 5, TRIANGLE, 0.01, 0, false, 330); reverb(b, 0.4, 0.7, false); c["sneak"] = b; }
    { Buffer b = sized(0.16); note(b, 0, 0.15, 110, 0.26, 12, PULSE, 0.002, 900, false, 100); c["denied"] = b; }
    { Buffer b = sized(0.24); note(b, 0, 0.22, 170, 0.5, 10, SINE, 0.002, 0, false, 120); note(b, 0, 0.1, 2500, 0.15, 40, NOISE, 0.001); c["box_shake"] = b; }
    { Buffer b = sized(0.55); note(b, 0, 0.18, 880, 0.32, 9, SOFT_SQUARE, 0.002, 4000); note(b, 0.14, 0.38, 660, 0.32, 6, SOFT_SQUARE, 0.002, 4000); note(b, 0, 0.06, 4000, 0.25, 50, NOISE, 0.001); c["tagged"] = b; }
    { Buffer b = sized(0.6); note(b, 0, 0.16, 62, 0.75, 14, SINE, 0.001, 0, false, 45); note(b, 0.2, 0.18, 58, 0.6, 14, SINE, 0.001, 0, false, 42); c["heartbeat"] = b; }
    { Buffer b = sized(0.95); note(b, 0, 0.9, 620, 0.32, 3, SUPERSAW, 0.004, 2600, false, 110); note(b, 0, 0.5, 2000, 0.15, 6, NOISE, 0.004); reverb(b, 0.35, 0.75, false); c["eliminated"] = b; }
    { Buffer b = sized(0.14); Note n; n.duration = 0.13; n.hz = 3000; n.end_hz = 1200; n.gain = 0.4; n.decay = 12; n.wave = NOISE; n.cutoff = 2000; n.cutoff_end = 7000; render(b, n); c["swish"] = b; }
    // Prize pool: a cascade of coins pouring into the glass bank, then a register chime.
    {
        Buffer b = sized(1.3); uint32_t seed = 0xC0FFEEu;
        for (int i = 0; i < 18; ++i) {
            double at = i * 0.035 + (double(xorshift(seed)) / UINT32_MAX) * 0.02;
            double pitch = midi(88 + int(xorshift(seed) % 9));
            note(b, at, 0.16, pitch, 0.09, 22, TRIANGLE, 0.001);
            note(b, at, 0.04, 8000, 0.03, 80, HAT, 0.0005);
        }
        note(b, 0.7, 0.55, midi(91), 0.22, 5, FM_BELL, 0.002);
        note(b, 0.7, 0.55, midi(98), 0.14, 6, SINE, 0.002);
        reverb(b, 0.3, 0.7, false);
        c["prize"] = b;
    }
    // Two-strike school bell: inharmonic FM partials with a long ring.
    Buffer bell = sized(2.6);
    for (double strike : {0.0, 0.3})
        for (auto partial : {std::pair<double, double>(1, .42), {2.0, .2}, {2.76, .18}, {5.4, .08}, {8.93, .03}})
            note(bell, strike, 2.2, 784 * partial.first, partial.second, 1.8 + partial.first * 0.35, partial.first == 1 ? FM_BELL : SINE, 0.002);
    reverb(bell, 0.35, 0.82, false);
    c["bell"] = std::move(bell);
    bank.menu = menu_track();
    bank.stems = match_stems();
    return bank;
}

Ref<AudioStreamWAV> LastBellAudio::stream(const Samples &samples, bool loop, double gain) {
    PackedByteArray pcm; pcm.resize(samples.size() * 2);
    uint8_t *out = pcm.ptrw();
    if (gain <= 0) {
        double peak = .85;
        for (float sample : samples) peak = std::max(peak, double(std::abs(sample)));
        gain = .85 / peak;
    }
    for (size_t n = 0; n < samples.size(); ++n) {
        int16_t value = int16_t(std::clamp(samples[n] * gain, -1.0, 1.0) * 32767);
        out[n * 2] = uint16_t(value) & 255; out[n * 2 + 1] = (uint16_t(value) >> 8) & 255;
    }
    Ref<AudioStreamWAV> wav; wav.instantiate();
    wav->set_format(AudioStreamWAV::FORMAT_16_BITS); wav->set_mix_rate(rate); wav->set_data(pcm);
    if (loop) { wav->set_loop_mode(AudioStreamWAV::LOOP_FORWARD); wav->set_loop_begin(0); wav->set_loop_end(int(samples.size())); }
    return wav;
}

void LastBellAudio::_bind_methods() {
    ClassDB::bind_method(D_METHOD("play", "cue", "pitch", "volume_db"), &LastBellAudio::play, DEFVAL(1.0), DEFVAL(0.0));
    ClassDB::bind_method(D_METHOD("stop"), &LastBellAudio::stop);
    ClassDB::bind_method(D_METHOD("play_music", "track"), &LastBellAudio::play_music);
    ClassDB::bind_method(D_METHOD("set_music_tension", "amount"), &LastBellAudio::set_music_tension);
    ClassDB::bind_method(D_METHOD("get_music_tension"), &LastBellAudio::get_music_tension);
    ClassDB::bind_method(D_METHOD("has_cue", "cue"), &LastBellAudio::has_cue);
}

void LastBellAudio::_ready() {
    set_process_mode(PROCESS_MODE_ALWAYS);
    for (int i = 0; i < 24; ++i) { auto voice = memnew(AudioStreamPlayer); voice->set_bus("SFX"); add_child(voice); voices.push_back(voice); }
    for (auto &player : music) { player = memnew(AudioStreamPlayer); player->set_bus("Music"); player->set_volume_db(-80); add_child(player); }
    for (const auto &item : std::map<String, String>{{"hit", "tag-impact"}, {"land", "landing"}}) {
        Ref<AudioStream> sample = ResourceLoader::get_singleton()->load("res://assets/game/audio/" + item.second + ".ogg");
        if (sample.is_valid()) streams[item.first] = sample;
    }
    rendering = std::async(std::launch::async, render_bank);
    set_process(true);
}

void LastBellAudio::_process(double delta) {
    if (rendering.valid() && rendering.wait_for(std::chrono::seconds(0)) == std::future_status::ready) {
        Bank bank = rendering.get();
        for (auto &item : bank.cues) {
            String cue(item.first.c_str());
            if (streams.find(cue) == streams.end()) streams[cue] = stream(item.second, false);
        }
        menu_stream = stream(bank.menu, true);
        // Stems share one gain so their balance is preserved when all are playing.
        double peak = 0.85;
        for (size_t i = 0; i < bank.stems[0].size(); ++i) {
            double sum = 0; for (auto &stem : bank.stems) sum += stem[i];
            peak = std::max(peak, std::abs(sum));
        }
        match_stream.instantiate();
        match_stream->set_stream_count(int(bank.stems.size()));
        for (int i = 0; i < int(bank.stems.size()); ++i) {
            match_stream->set_sync_stream(i, stream(bank.stems[i], true, 0.85 / peak));
            match_stream->set_sync_stream_volume(i, layer_db[i]);
        }
        String requested = wanted; current = ""; play_music(requested);
    }
    if (!music[0]) return;
    // Smooth tension and fade the stems in as the match heats up.
    smoothed += (tension - smoothed) * std::min(1.0, delta * 0.8);
    auto ramp = [](double x, double from, double to) { return std::clamp((x - from) / (to - from), 0.0, 1.0); };
    const double targets[4] = {0.0, -14.0 + 14.0 * ramp(smoothed, 0.0, 0.3), -40.0 + 40.0 * ramp(smoothed, 0.15, 0.45), -40.0 + 40.0 * ramp(smoothed, 0.6, 0.95)};
    for (int i = 0; i < 4; ++i) {
        layer_db[i] += (targets[i] - layer_db[i]) * std::min(1.0, delta * 2.5);
        if (match_stream.is_valid() && i < match_stream->get_stream_count()) match_stream->set_sync_stream_volume(i, layer_db[i] < -39.0 ? -80.0 : layer_db[i]);
    }
    crossfade = std::min(1.0, crossfade + delta / 1.2);
    duck = std::max(0.0, duck - delta);
    double level = 0.5 * (duck > 0 ? 0.5 + 0.5 * (1.0 - duck / 0.75) : 1.0);
    music[active]->set_volume_linear(level * std::sin(crossfade * 1.57079632679));
    music[1 - active]->set_volume_linear(level * std::cos(crossfade * 1.57079632679));
    if (crossfade >= 1 && music[1 - active]->is_playing()) music[1 - active]->stop();
}

void LastBellAudio::_exit_tree() {
    if (rendering.valid()) rendering.wait();
    // Release cached GPU textures while the rendering server still exists.
    LastBellTextures::clear_cache();
    LastBellHuman::clear_cache();
}

void LastBellAudio::play(String cue, double pitch, double volume_db) {
    auto found = streams.find(cue); if (found == streams.end() || voices.empty()) return;
    auto now = Time::get_singleton()->get_ticks_msec();
    auto recent = last_played.find(cue);
    if (recent != last_played.end() && now - recent->second < (cue == "step" ? 110u : 35u)) return;
    last_played[cue] = now;
    if (cue == "bell" || cue == "red" || cue == "tagged" || cue == "warning" || cue == "eliminated") duck = .75;
    // Subtle pitch variety keeps repeated cues from sounding mechanical.
    if (cue == "step" || cue == "hit" || cue == "land" || cue == "coin" || cue == "jump" || cue == "swish")
        pitch *= 1.0 + (double(xorshift(jitter)) / UINT32_MAX - 0.5) * 0.09;
    AudioStreamPlayer *voice = nullptr;
    for (size_t i = 0; i < voices.size() && !voice; ++i) {
        auto candidate = voices[(next_voice + i) % voices.size()];
        if (!candidate->is_playing()) voice = candidate;
    }
    if (!voice) voice = voices[next_voice % voices.size()];
    ++next_voice;
    voice->set_stream(found->second); voice->set_pitch_scale(std::clamp(pitch, .5, 2.0)); voice->set_volume_db(std::clamp(volume_db, -60.0, 3.0)); voice->play();
}

void LastBellAudio::stop() { for (auto voice : voices) voice->stop(); }

void LastBellAudio::play_music(String track) {
    wanted = track;
    Ref<AudioStream> selected;
    if (track == "match") selected = match_stream; else if (track == "menu") selected = menu_stream;
    if (selected.is_null() || current == track || !music[0]) return;
    if (track == "match") { tension = smoothed = 0.0; layer_db[1] = -14.0; layer_db[2] = layer_db[3] = -60.0; }
    current = track; active = 1 - active; crossfade = 0;
    music[active]->set_stream(selected); music[active]->set_volume_db(-80); music[active]->play();
}

void LastBellAudio::set_music_tension(double amount) { tension = std::clamp(amount, 0.0, 1.0); }
bool LastBellAudio::has_cue(String cue) const { return streams.find(cue) != streams.end(); }
}
