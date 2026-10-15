#pragma once
#include <godot_cpp/classes/node.hpp>
#include <godot_cpp/classes/audio_stream_player.hpp>
#include <godot_cpp/classes/audio_stream_wav.hpp>
#include <godot_cpp/classes/audio_stream_synchronized.hpp>
#include <future>
#include <map>
#include <vector>
#include <string>

namespace lastbell {
// Procedural sound: every cue and both music tracks are synthesised on a worker thread at
// start-up. The match track is four synchronised stems (groove, drums, melody, intensity)
// whose volumes follow set_music_tension(), so the music builds as the match heats up.
class LastBellAudio : public godot::Node {
    GDCLASS(LastBellAudio, godot::Node);
public:
    using Samples = std::vector<float>;
    struct Bank { std::map<std::string, Samples> cues; std::vector<Samples> stems; Samples menu; };
private:
    std::future<Bank> rendering;
    std::map<godot::String, godot::Ref<godot::AudioStreamWAV>> streams;
    godot::Ref<godot::AudioStreamSynchronized> match_stream;
    godot::Ref<godot::AudioStreamWAV> menu_stream;
    std::map<godot::String, uint64_t> last_played;
    std::vector<godot::AudioStreamPlayer *> voices;
    godot::AudioStreamPlayer *music[2] = {nullptr, nullptr};
    godot::String wanted, current;
    int active = 0, next_voice = 0;
    double crossfade = 1.0, duck = 0.0, tension = 0.0, smoothed = 0.0;
    double layer_db[4] = {0.0, -60.0, -60.0, -60.0};
    uint32_t jitter = 0x9e3779b9u;
    static Bank render_bank();
    static godot::Ref<godot::AudioStreamWAV> stream(const Samples &, bool, double gain = 0.0);
protected:
    static void _bind_methods();
public:
    void _ready() override;
    void _process(double delta) override;
    void _exit_tree() override;
    void play(godot::String cue, double pitch = 1.0, double volume_db = 0.0);
    void stop();
    void play_music(godot::String track);
    void set_music_tension(double amount);
    double get_music_tension() const { return tension; }
    bool has_cue(godot::String cue) const;
};
}
